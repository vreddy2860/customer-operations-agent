import { LightningElement } from 'lwc';
export default class SupportDemoWorkspace extends LightningElement {
    caseId;
    agentBusy = false;
    draftBusy = false;
    get interactionLocked() { return this.agentBusy || this.draftBusy; }
    draftState(event) { this.draftBusy = event.detail.busy; }
    draftFromGuide(event) { this.template.querySelector('c-support-grounded-draft')?.generate(event.detail.caseId, event.detail.guideId); }
    selectCase(event) { this.caseId = event.detail.caseId; }
    agentState(event) { this.agentBusy = event.detail.busy; }
    refreshAfterAgent() { this.template.querySelector('c-support-agent-console')?.refreshSelectedCase(); }
}
