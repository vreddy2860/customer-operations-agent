import { LightningElement, api } from 'lwc';
import loadProfile from '@salesforce/apex/SupportData360Controller.loadProfile';
export default class SupportCustomerProfile extends LightningElement {
    _caseId; profile; busy = false; requestNumber = 0;
    @api get caseId() { return this._caseId; }
    set caseId(value) { if (value !== this._caseId) { this._caseId = value; this.reload(); } }
    get connected() { return this.profile?.state === 'CONNECTED'; }
    @api async reload() {
        const request = ++this.requestNumber;
        if (!this.caseId) { this.profile = null; return; }
        this.busy = true; this.profile = null;
        try {
            const profile = await loadProfile({ caseId: this.caseId });
            if (request === this.requestNumber) this.profile = profile;
        } catch (error) {
            if (request === this.requestNumber) this.profile = { state: 'UNAVAILABLE', message: error.body?.message || 'Customer enrichment is unavailable.' };
        } finally { if (request === this.requestNumber) this.busy = false; }
    }
}
