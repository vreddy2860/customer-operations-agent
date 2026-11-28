import { LightningElement } from 'lwc';
import startConversation from '@salesforce/apex/SupportAgentChatController.startConversation';
import sendMessage from '@salesforce/apex/SupportAgentChatController.sendMessage';
export default class SupportAgentChat extends LightningElement {
    caseId; conversationId; draft = ''; messages = []; busy = false; error = '';
    get sendDisabled() { return this.busy || !this.caseId || !this.draft.trim(); }
    chooseCase(event) { this.caseId = event.detail.recordId; this.reset(); }
    reset() { this.conversationId = null; this.messages = []; this.error = ''; }
    changeDraft(event) { this.draft = event.target.value; }
    async send() {
        this.busy = true; this.error = '';
        const message = this.draft;
        try {
            if (!this.conversationId) this.conversationId = await startConversation({ caseId: this.caseId });
            const text = await sendMessage({ conversationId: this.conversationId, caseId: this.caseId, message });
            this.messages = [...this.messages, { id: this.messages.length + '-user', role: 'You', text: message },
                { id: this.messages.length + '-agent', role: 'Agent', text }];
            this.draft = '';
        } catch (error) { this.error = error.body?.message || error.message; }
        finally { this.busy = false; }
    }
}
