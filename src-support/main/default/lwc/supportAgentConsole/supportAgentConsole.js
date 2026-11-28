import { LightningElement, api } from 'lwc';
import searchCases from '@salesforce/apex/SupportConsoleController.searchCases';
import loadCase from '@salesforce/apex/SupportConsoleController.loadCase';
import findGuides from '@salesforce/apex/SupportConsoleController.findGuides';
import prepare from '@salesforce/apex/SupportConsoleController.prepare';
import confirm from '@salesforce/apex/SupportConsoleController.confirm';
import reject from '@salesforce/apex/SupportConsoleController.reject';

export default class SupportAgentConsole extends LightningElement {
    @api interactionLocked = false;
    @api enhanced = false;
    draftFromGuide(event) {
        this.dispatchEvent(new CustomEvent('draftrequest', { detail: { caseId: this.selectedCase.Id, guideId: event.currentTarget.dataset.id } }));
    }
    get workDisabled() { return this.busy || this.interactionLocked; }
    @api async refreshSelectedCase() {
        if (this.selectedCase) await this.run(async () => { await this.refresh(); });
    }
    cases = []; selectedCase; slots = []; guides = []; appointments = []; handoffs = []; pending = [];
    searchTerm = ''; issue = ''; kind = 'BOOK'; slotId = ''; value = ''; error = ''; notice = ''; busy = false;
    kinds = [{ label: 'Book support appointment', value: 'BOOK' }, { label: 'Add support note', value: 'NOTE' },
        { label: 'Change case status', value: 'STATUS' }, { label: 'Request human handoff', value: 'HANDOFF' }];
    statuses = [{ label: 'New', value: 'New' }, { label: 'Working', value: 'Working' }, { label: 'Closed', value: 'Closed' }];
    connectedCallback() { this.search(); }
    get hasCase() { return !!this.selectedCase; }
    get isBooking() { return this.kind === 'BOOK'; }
    get isStatus() { return this.kind === 'STATUS'; }
    get isText() { return this.kind === 'NOTE' || this.kind === 'HANDOFF'; }
    get accountName() { return this.selectedCase?.Account?.Name || 'No account linked'; }
    get contactName() { return this.selectedCase?.Contact?.Name || 'No contact linked'; }
    get caseLink() { return this.selectedCase ? '/' + this.selectedCase.Id : '#'; }
    get slotOptions() { return this.slots.map(s => ({ value: s.Id, label: new Date(s.Start__c).toLocaleString() + ' (' + (s.Capacity__c - s.Reserved__c) + ' available)' })); }
    get guideCount() { return this.guides.length + ' references'; }
    onSearch(event) { this.searchTerm = event.target.value; }
    onIssue(event) { this.issue = event.target.value; }
    onKind(event) { this.kind = event.detail.value; this.value = ''; this.slotId = ''; }
    onSlot(event) { this.slotId = event.detail.value; }
    onValue(event) { this.value = event.detail?.value ?? event.target.value; }
    async run(task) {
        this.busy = true; this.error = ''; this.notice = '';
        try { await task(); } catch (error) { this.error = error.body?.message || error.message || 'Request failed.'; }
        finally { this.busy = false; }
    }
    async search() { await this.run(async () => { this.cases = await searchCases({ searchTerm: this.searchTerm }); }); }
    async select(event) {
        const caseId = event.currentTarget.dataset.id;
        if (this.workDisabled) return;
        await this.run(async () => { this.guides = []; this.slotId = ''; this.value = '';
            const candidate = this.cases.find(item => item.Id === caseId);
            this.issue = /network/i.test(candidate?.Subject) ? 'network' : /thermal/i.test(candidate?.Subject) ? 'thermal' : 'power'; await this.refresh(caseId); });
    }
    async refresh(caseId = this.selectedCase?.Id) {
        const data = await loadCase({ caseId });
        this.selectedCase = data.selectedCase; this.slots = data.slots;
        this.appointments = data.appointments; this.handoffs = data.handoffs; this.pending = data.pending;
        this.dispatchEvent(new CustomEvent('casechange', { detail: { caseId } }));
    }
    async retrieve() { await this.run(async () => { this.guides = (await findGuides({ issue: this.issue })).map(guide => ({ ...guide, recordUrl: '/' + guide.Id })); }); }
    async preview() {
        await this.run(async () => {
            await prepare({ caseId: this.selectedCase.Id, kind: this.kind, slotId: this.slotId || null, value: this.value });
            await this.refresh(); this.notice = 'Preview prepared. Review the exact change below.';
        });
    }
    async commit(event) {
        const operationId = event.currentTarget.dataset.id;
        await this.run(async () => {
            const result = await confirm({ operationId });
            // Keep the operation visible if refresh fails, so retry uses the same identity.
            this.notice = result; await this.refresh(); this.notice = result;
        });
    }
    async cancel(event) {
        const operationId = event.currentTarget.dataset.id;
        await this.run(async () => { await reject({ operationId }); await this.refresh(); });
    }
    async reload() { await this.run(async () => { await this.refresh(); }); }
}
