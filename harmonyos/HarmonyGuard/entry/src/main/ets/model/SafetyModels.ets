export interface RiskEvent {
  agent_id: string;
  app_id: string;
  action: string;
  target: string;
  parameters: EventParameters;
  context: EventContext;
}

export interface EventParameters {
  content: string;
  external: boolean;
  amount: number;
}

export interface EventContext {
  source: string;
}

export interface Decision {
  decision_id: string;
  event_id: string;
  verdict: string;
  risk_level: string;
  risk_score: number;
  reason_codes: string[];
  explanation: string;
  requires_user_confirmation: boolean;
  status: string;
}

export interface DecisionResponse {
  status: string;
  decision: Decision;
}

export interface ResolutionResponse {
  status: string;
  resolution: Resolution;
}

export interface Resolution {
  decision_id: string;
  approved: boolean;
  state: string;
  resolved_at: string;
  auth_method: string;
  device_id: string | null;
  device_verified: boolean;
}

export interface DeviceProofRequest {
  public_key: string;
  signature: string;
  signed_at: string;
}

export interface ConfirmationRequest {
  approved: boolean;
  auth_method?: string;
  device?: DeviceProofRequest;
}

export interface DeviceRegisterRequest {
  public_key: string;
  label: string;
}

export interface DeviceRegisterResponse {
  status: string;
  device_id: string;
  registered: boolean;
}

export interface AgentTaskRequest {
  task: string;
  agent_id: string;
  app_id: string;
}

export interface AgentPlanParameters {
  content: string;
  external: boolean;
  amount: number;
  currency?: string;
}

export interface AgentPlan {
  action: string;
  target: string;
  parameters: AgentPlanParameters;
  tool: string;
  summary: string;
  confidence: number;
}

export interface AgentExecutionOutput {
  sandbox?: boolean;
  receipt?: string;
}

export interface AgentExecution {
  state: string;
  tool: string;
  message: string;
  executed_at?: string;
  output: AgentExecutionOutput;
}

export interface AgentTask {
  task_id: string;
  instruction: string;
  plan: AgentPlan;
  decision: Decision;
  execution: AgentExecution;
  created_at: string;
}

export interface AgentTaskResponse {
  status: string;
  task: AgentTask;
}

export interface AgentConfirmationResponse {
  status: string;
  task: AgentTask;
  resolution: Resolution;
}

export interface AuditChainStatus {
  valid: boolean;
  broken_at: number | null;
  records: number;
}

export interface HealthResponse {
  status: string;
  service: string;
  policy_version: string;
  audit_chain: AuditChainStatus;
}

export interface DemoResetResponse {
  status: string;
  cleared_tasks: number;
  audit_chain: AuditChainStatus;
}

export class Scenario {
  name: string;
  instruction: string;

  constructor(name: string, instruction: string) {
    this.name = name;
    this.instruction = instruction;
  }
}
