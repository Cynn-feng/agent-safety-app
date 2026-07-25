import { http } from '@kit.NetworkKit';
import {
  AgentConfirmationResponse,
  AgentTaskRequest,
  AgentTaskResponse,
  ConfirmationRequest,
  DecisionResponse,
  DemoResetResponse,
  DeviceProofRequest,
  DeviceRegisterRequest,
  DeviceRegisterResponse,
  HealthResponse,
  ResolutionResponse,
  RiskEvent
} from '../model/SafetyModels';

// 模拟器使用 10.0.2.2 访问宿主机；真机可在后续设置页切换为局域网 HTTPS 地址。
const DEFAULT_SERVER_BASE_URL: string = 'http://10.0.2.2:5000';

export class SafetyGateway {
  private static serverBaseUrl: string = DEFAULT_SERVER_BASE_URL;

  static configure(serverBaseUrl: string): void {
    const normalized = serverBaseUrl.trim().replace(/\/$/, '');
    SafetyGateway.serverBaseUrl = normalized.length > 0 ? normalized : DEFAULT_SERVER_BASE_URL;
  }

  static getServerBaseUrl(): string {
    return SafetyGateway.serverBaseUrl;
  }

  static async decide(event: RiskEvent): Promise<DecisionResponse> {
    return SafetyGateway.post<DecisionResponse>('/api/v1/decision', event);
  }

  static async confirm(decisionId: string, approved: boolean, authMethod: string = 'button'): Promise<ResolutionResponse> {
    const body: ConfirmationRequest = { approved: approved, auth_method: authMethod };
    return SafetyGateway.post<ResolutionResponse>(
      `/api/v1/decisions/${decisionId}/confirm`, body
    );
  }

  static async runAgentTask(task: string): Promise<AgentTaskResponse> {
    const body: AgentTaskRequest = {
      task: task,
      agent_id: 'harmonyguard-harmony-agent',
      app_id: 'com.zhice.harmonyguard'
    };
    return SafetyGateway.post<AgentTaskResponse>('/api/v1/agent/tasks', body);
  }

  static async confirmAgentTask(taskId: string, approved: boolean, authMethod: string = 'button',
                                device?: DeviceProofRequest): Promise<AgentConfirmationResponse> {
    const body: ConfirmationRequest = { approved: approved, auth_method: authMethod };
    if (device) {
      body.device = device;
    }
    return SafetyGateway.post<AgentConfirmationResponse>(`/api/v1/agent/tasks/${taskId}/confirm`, body);
  }

  static async registerDevice(publicKey: string, label: string): Promise<DeviceRegisterResponse> {
    const body: DeviceRegisterRequest = { public_key: publicKey, label: label };
    return SafetyGateway.post<DeviceRegisterResponse>('/api/v1/agent/device/register', body);
  }

  static async checkHealth(): Promise<HealthResponse> {
    return SafetyGateway.request<HealthResponse>('/api/v1/health', http.RequestMethod.GET, undefined);
  }

  static async resetDemoTasks(): Promise<DemoResetResponse> {
    return SafetyGateway.post<DemoResetResponse>('/api/v1/agent/demo/reset', {});
  }

  private static async post<T>(path: string, body: Object): Promise<T> {
    return SafetyGateway.request<T>(path, http.RequestMethod.POST, JSON.stringify(body));
  }

  private static async request<T>(path: string, method: http.RequestMethod, extraData?: string): Promise<T> {
    const client = http.createHttp();
    try {
      const options: http.HttpRequestOptions = {
        method: method,
        header: { 'Content-Type': 'application/json' },
        connectTimeout: 5000,
        readTimeout: 10000
      };
      if (extraData !== undefined) {
        options.extraData = extraData;
      }
      const response = await client.request(`${SafetyGateway.serverBaseUrl}${path}`, options);
      const text: string = typeof response.result === 'string' ? response.result : JSON.stringify(response.result);
      if (response.responseCode < 200 || response.responseCode >= 300) {
        throw new Error(SafetyGateway.describeHttpError(response.responseCode, text));
      }
      return JSON.parse(text) as T;
    } catch (error) {
      const message = error instanceof Error ? error.message : '未知网络错误';
      throw new Error(message);
    } finally {
      try {
        client.destroy();
      } catch (_) {
        // 连接已由系统回收时无需再次处理。
      }
    }
  }

  // 非 2xx 时优先展示服务端返回的业务错误（如重复确认、授权过期），而不是只有状态码。
  private static describeHttpError(code: number, body: string): string {
    try {
      const payload = JSON.parse(body);
      if (payload && typeof payload.error === 'string' && payload.error.length > 0) {
        return `${payload.error}（HTTP ${code}）`;
      }
    } catch (_) {
      // 错误体不是 JSON 时回退到状态码提示。
    }
    return `安全网关返回错误：${code}`;
  }
}
