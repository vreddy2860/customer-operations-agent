import { LightningElement, api } from 'lwc';
import startConversation from '@salesforce/apex/SupportAgentChatController.startConversation';
import sendMessage from '@salesforce/apex/SupportAgentChatController.sendMessage';
export default class SupportAgentChat extends LightningElement {
    _caseId;
    @api embedded = false;
    @api externalBusy = false;
    get controlsDisabled() { return this.busy || this.externalBusy; }
    @api get caseId() { return this._caseId; }
    set caseId(value) { if (value !== this._caseId) { this._caseId = value; this.reset(); } }
    get showPicker() { return !this.embedded; }
    get hasCase() { return !!this.caseId; }
    suggestions = [
        { key: 'context', label: 'Customer context', message: 'Look up the selected case and summarize the customer, issue, and current status.' },
        { key: 'guidance', label: 'Support guidance', message: 'Find the relevant support guidance for this case. Cite the returned source guide and version. Explain any missing evidence.' },
        { key: 'slots', label: 'Appointment slots', message: 'List actual future support appointment slots for the selected case. Do not prepare or commit a booking yet.' }
    ];
    useSuggestion(event) { this.draft = this.suggestions.find(item => item.key === event.currentTarget.dataset.key).message; }
    conversationId; draft = ''; messages = []; busy = false; error = '';
    get sendDisabled() { return this.controlsDisabled || !this.caseId || !this.draft.trim(); }
    chooseCase(event) { this.caseId = event.detail.recordId; this.reset(); }
    reset() { this.conversationId = null; this.messages = []; this.error = ''; }
    changeDraft(event) { this.draft = event.target.value; }
    async send() {
        this.busy = true; this.error = '';
        this.dispatchEvent(new CustomEvent('busychange', { detail: { busy: true } }));
        const message = this.draft;
        try {
            if (!this.conversationId) this.conversationId = await startConversation({ caseId: this.caseId });
            const text = await sendMessage({ conversationId: this.conversationId, caseId: this.caseId, message });
            this.messages = [...this.messages, { id: this.messages.length + '-user', role: 'You', text: message },
                { id: this.messages.length + '-agent', role: 'Agent', text }];
            this.draft = '';
            this.dispatchEvent(new CustomEvent('response', { detail: { caseId: this.caseId } }));
        } catch (error) { this.error = error.body?.message || error.message; }
        finally { this.busy = false; this.dispatchEvent(new CustomEvent('busychange', { detail: { busy: false } })); }
    }
}
