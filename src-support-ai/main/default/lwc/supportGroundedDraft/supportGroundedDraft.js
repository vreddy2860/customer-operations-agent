import { LightningElement, api } from 'lwc';
import generateDraft from '@salesforce/apex/SupportGroundedDraftController.generateDraft';
export default class SupportGroundedDraft extends LightningElement {
    result; error = ''; busy = false; _caseId;
    @api get caseId() { return this._caseId; }
    set caseId(value) { if (value !== this._caseId) { this._caseId = value; this.result = null; this.error = ''; } }
    get sourceLink() { return this.result ? '/' + this.result.guideId : '#'; }
    @api async generate(caseId, guideId) {
        this.busy = true; this.error = ''; this.result = null;
        this.dispatchEvent(new CustomEvent('busychange', { detail: { busy: true } }));
        try { this.result = await generateDraft({ caseId, guideId }); }
        catch (error) { this.error = error.body?.message || error.message; }
        finally { this.busy = false; this.dispatchEvent(new CustomEvent('busychange', { detail: { busy: false } })); }
    }
}
