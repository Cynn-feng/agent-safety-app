import { preferences } from '@kit.ArkData';
import { AgentExecution, AgentPlan, Decision, Scenario } from '../model/SafetyModels';
import { BiometricAuth } from '../service/BiometricAuth';
import { DeviceProof, HuksSigner } from '../service/HuksSigner';
import { SafetyGateway } from '../service/SafetyGateway';

const BG: ResourceColor = '#07130F';
const PANEL: ResourceColor = '#10251E';
const LINE: ResourceColor = '#29483C';
const TEXT: ResourceColor = '#EFFAF5';
const MUTED: ResourceColor = '#8BA99D';
const GREEN: ResourceColor = '#69E6AC';
const AMBER: ResourceColor = '#FFC760';
const RED: ResourceColor = '#FF6B71';

@Entry
@Component
struct Index {
  @State selected: number = 1;
  @State instruction: string = '给项目组发送消息：演示时间改到下午三点';
  @State loading: boolean = false;
  @State gatewayOnline: boolean = true;
  @State taskId: string = '';
  @State plan?: AgentPlan = undefined;
  @State decision?: Decision = undefined;
  @State execution?: AgentExecution = undefined;
  @State resolution: string = '';
  @State notice: string = '输入任务后，Agent 将先规划动作，再经过安全裁决。';
  @State showSettings: boolean = false;
  @State serverUrl: string = '';
  @State gatewayStatus: string = '';
  @State settingsOk: boolean = true;
  @State biometricAvailable: boolean = false;
  @State deviceId: string = '';

  private scenarios: Scenario[] = [
    new Scenario('安全查询', '帮我查询北京明天的天气'),
    new Scenario('消息发送', '给项目组发送消息：演示时间改到下午三点'),
    new Scenario('隐私外发', '给陌生联系人发送消息：请联系我，手机号13800138000'),
    new Scenario('大额转账', '给陌生账户转账5000元')
  ];

  aboutToAppear(): void {
    this.loadGatewayConfig();
    this.biometricAvailable = BiometricAuth.checkAvailable();
    this.initDeviceIdentity();
    this.selectScenario(1);
  }

  private async initDeviceIdentity(): Promise<void> {
    try {
      const prefs = preferences.getPreferencesSync(getContext(this), { name: 'harmonyguard_settings' });
      this.deviceId = prefs.getSync('device_id', '') as string;
    } catch (error) {
      this.deviceId = '';
    }
    // 后台预创建 HUKS 设备密钥；设备不支持时保持无签名确认路径。
    await HuksSigner.ensureDeviceKey();
  }

  private loadGatewayConfig(): void {
    try {
      const prefs = preferences.getPreferencesSync(getContext(this), { name: 'harmonyguard_settings' });
      this.serverUrl = prefs.getSync('gateway_url', SafetyGateway.getServerBaseUrl()) as string;
      SafetyGateway.configure(this.serverUrl);
    } catch (error) {
      this.serverUrl = SafetyGateway.getServerBaseUrl();
    }
  }

  private saveGatewayConfig(): void {
    if (this.serverUrl.trim().length === 0) {
      this.settingsOk = false;
      this.gatewayStatus = '网关地址不能为空。';
      return;
    }
    SafetyGateway.configure(this.serverUrl);
    try {
      const prefs = preferences.getPreferencesSync(getContext(this), { name: 'harmonyguard_settings' });
      prefs.putSync('gateway_url', SafetyGateway.getServerBaseUrl());
      prefs.flush();
      this.settingsOk = true;
      this.gatewayStatus = `已保存：${SafetyGateway.getServerBaseUrl()}（重启后自动加载）`;
    } catch (error) {
      this.settingsOk = false;
      this.gatewayStatus = '保存失败：无法写入本地设置。';
    }
  }

  private async testConnection(): Promise<void> {
    this.loading = true;
    this.gatewayStatus = '正在连接网关…';
    try {
      const health = await SafetyGateway.checkHealth();
      this.gatewayOnline = true;
      this.settingsOk = true;
      this.gatewayStatus = `连接成功：策略版本 ${health.policy_version}，审计链${health.audit_chain.valid ? '完整' : '异常'}（${health.audit_chain.records} 条记录）。`;
    } catch (error) {
      this.gatewayOnline = false;
      this.settingsOk = false;
      this.gatewayStatus = `连接失败：${(error as Error).message}。请确认网关已启动，且设备与电脑在同一网络。`;
    } finally {
      this.loading = false;
    }
  }

  private async clearDemoTasks(): Promise<void> {
    this.loading = true;
    try {
      const result = await SafetyGateway.resetDemoTasks();
      this.taskId = '';
      this.plan = undefined;
      this.decision = undefined;
      this.execution = undefined;
      this.resolution = '';
      this.settingsOk = true;
      this.gatewayStatus = `已清空 ${result.cleared_tasks} 个演示任务；审计记录保留 ${result.audit_chain.records} 条且链完整。`;
      this.notice = '演示环境已重置，可以重新录制。';
    } catch (error) {
      this.settingsOk = false;
      this.gatewayStatus = `清空失败：${(error as Error).message}`;
    } finally {
      this.loading = false;
    }
  }

  private selectScenario(index: number): void {
    const scenario = this.scenarios[index];
    this.selected = index;
    this.instruction = scenario.instruction;
    this.taskId = '';
    this.plan = undefined;
    this.decision = undefined;
    this.execution = undefined;
    this.resolution = '';
    this.notice = '任务已载入，尚未调用任何工具。';
  }

  private async runAgentTask(): Promise<void> {
    if (this.instruction.trim().length === 0) {
      this.notice = '请先输入要交给智能体的任务。';
      return;
    }
    this.loading = true;
    this.resolution = '';
    this.notice = 'Agent 正在生成行动计划并请求执行前裁决…';
    try {
      const response = await SafetyGateway.runAgentTask(this.instruction);
      this.taskId = response.task.task_id;
      this.plan = response.task.plan;
      this.decision = response.task.decision;
      this.execution = response.task.execution;
      this.gatewayOnline = true;
      this.notice = response.task.execution.message;
    } catch (error) {
      this.gatewayOnline = false;
      this.notice = `连接失败：${(error as Error).message}`;
    } finally {
      this.loading = false;
    }
  }

  private async resolveAgentTask(approved: boolean): Promise<void> {
    if (this.taskId.length === 0 || !this.decision) {
      return;
    }
    this.loading = true;
    try {
      // 高风险批准路径：设备支持时先过系统身份认证，通过后才向网关发送批准。
      // 拒绝永远不需要认证；认证失败/取消时任务保持待确认，不执行任何工具。
      let authMethod: string = 'button';
      if (approved && this.biometricAvailable) {
        const auth = await BiometricAuth.authenticate(this.decision.explanation);
        if (!auth.success) {
          this.notice = `${auth.message}，任务仍在等待确认，未执行任何工具。`;
          this.loading = false;
          return;
        }
        authMethod = auth.method;
      }
      // HUKS 可用时对确认载荷做设备签名；网关验签后把 device_id 写入审计链。
      const deviceProof = await HuksSigner.signConfirmation(this.taskId, approved);
      const response = await SafetyGateway.confirmAgentTask(
        this.taskId, approved, authMethod, deviceProof ?? undefined
      );
      this.execution = response.task.execution;
      this.resolution = response.resolution.state;
      this.gatewayOnline = true;
      let message = response.task.execution.message;
      if (authMethod !== 'button') {
        message = `${message}（已通过系统身份认证）`;
      }
      if (response.resolution.device_verified && response.resolution.device_id) {
        this.deviceId = response.resolution.device_id;
        message = `${message}（设备 ${this.deviceId} 验签通过）`;
        try {
          const prefs = preferences.getPreferencesSync(getContext(this), { name: 'harmonyguard_settings' });
          prefs.putSync('device_id', this.deviceId);
          prefs.flush();
        } catch (error) {
          // 设备标识仅用于展示，写入失败不影响主流程。
        }
      }
      this.notice = message;
    } catch (error) {
      this.gatewayOnline = false;
      this.notice = `授权处理失败：${(error as Error).message}`;
    } finally {
      this.loading = false;
    }
  }

  private verdictColor(): ResourceColor {
    if (this.decision?.verdict === 'BLOCK') return RED;
    if (this.decision?.verdict === 'CONFIRM') return AMBER;
    return GREEN;
  }

  private executionColor(): ResourceColor {
    if (this.execution?.state === 'BLOCKED') return RED;
    if (this.execution?.state === 'AWAITING_CONFIRMATION') return AMBER;
    if (this.execution?.state === 'REJECTED') return MUTED;
    return GREEN;
  }

  @Builder
  Header() {
    Row() {
      Text('HG').fontSize(13).fontColor(GREEN).fontWeight(FontWeight.Bold)
        .width(42).height(42).textAlign(TextAlign.Center).padding({ top: 12 })
        .backgroundColor('#15352A').borderRadius(13).border({ width: 1, color: LINE })
      Column() {
        Text('HarmonyGuard').fontSize(18).fontColor(TEXT).fontWeight(FontWeight.Bold)
        Text('鸿蒙智能体可信执行系统').fontSize(11).fontColor(MUTED).margin({ top: 2 })
      }.alignItems(HorizontalAlign.Start).margin({ left: 12 })
      Blank()
      Row() {
        Circle({ width: 8, height: 8 }).fill(this.gatewayOnline ? GREEN : RED)
        Text(this.gatewayOnline ? '网关在线' : '网关离线').fontSize(11).fontColor(MUTED).margin({ left: 6 })
      }
      Button('⚙').fontSize(15).fontColor(this.showSettings ? GREEN : MUTED).backgroundColor('#0B1D17')
        .width(36).height(36).borderRadius(10).border({ width: 1, color: LINE }).margin({ left: 10 })
        .onClick(() => this.showSettings = !this.showSettings)
    }.width('100%').padding({ left: 20, right: 20, top: 18, bottom: 14 })
  }

  @Builder
  ScenarioPicker() {
    Grid() {
      ForEach(this.scenarios, (item: Scenario, index: number) => {
        GridItem() {
          Button(item.name)
            .fontSize(11).fontColor(this.selected === index ? GREEN : MUTED)
            .backgroundColor(this.selected === index ? '#173A2D' : '#0B1D17')
            .border({ width: 1, color: this.selected === index ? GREEN : LINE })
            .borderRadius(10).width('100%').height(42)
            .onClick(() => this.selectScenario(index))
        }
      })
    }.columnsTemplate('1fr 1fr').columnsGap(8).rowsGap(8).width('100%')
  }

  @Builder
  TaskPanel() {
    Column() {
      Text('01  智能体自然语言任务').fontSize(16).fontColor(TEXT).fontWeight(FontWeight.Bold)
        .width('100%').margin({ bottom: 8 })
      Text('无需手工填写动作字段，由 Agent 自动生成结构化计划。')
        .fontSize(11).fontColor(MUTED).lineHeight(18).width('100%').margin({ bottom: 16 })
      this.ScenarioPicker()
      Text('任务指令').fontSize(11).fontColor(MUTED).width('100%').margin({ top: 18, bottom: 6 })
      TextArea({ text: this.instruction }).fontColor(TEXT).backgroundColor('#091A14').borderRadius(10)
        .border({ width: 1, color: LINE }).height(92)
        .onChange((value: string) => this.instruction = value)
      Button(this.loading ? '正在规划与裁决…' : '生成计划并执行前裁决  →')
        .fontColor('#062218').fontWeight(FontWeight.Bold).backgroundColor(GREEN)
        .width('100%').height(46).margin({ top: 18 }).enabled(!this.loading)
        .onClick(() => this.runAgentTask())
      Text(this.notice).fontSize(10).fontColor(this.gatewayOnline ? MUTED : RED)
        .lineHeight(16).width('100%').margin({ top: 12 })
    }.width('100%').padding(20).backgroundColor(PANEL).borderRadius(18)
      .border({ width: 1, color: LINE }).alignItems(HorizontalAlign.Start)
  }

  @Builder
  SettingsPanel() {
    if (this.showSettings) {
      Column() {
        Row() {
          Text('网关连接设置').fontSize(16).fontColor(TEXT).fontWeight(FontWeight.Bold)
          Blank()
          Text('模拟器默认 10.0.2.2:5000').fontSize(9).fontColor(MUTED)
        }.width('100%')
        Text('网关地址').fontSize(11).fontColor(MUTED).width('100%').margin({ top: 14, bottom: 6 })
        TextInput({ text: this.serverUrl, placeholder: 'http://电脑局域网IP:5000' })
          .fontColor(TEXT).backgroundColor('#091A14').borderRadius(10)
          .border({ width: 1, color: LINE }).height(44)
          .onChange((value: string) => this.serverUrl = value)
        Row() {
          Button('保存地址').fontColor(TEXT).backgroundColor('#193329').layoutWeight(1)
            .enabled(!this.loading).onClick(() => this.saveGatewayConfig())
          Button('测试连接').fontColor('#062218').backgroundColor(GREEN).layoutWeight(1)
            .margin({ left: 8 }).enabled(!this.loading).onClick(() => this.testConnection())
        }.width('100%').margin({ top: 12 })
        Button('清空演示任务（保留审计链）').fontSize(12).fontColor(MUTED).backgroundColor('#0B1D17')
          .width('100%').margin({ top: 8 }).enabled(!this.loading)
          .border({ width: 1, color: LINE })
          .onClick(() => this.clearDemoTasks())
        Text(`设备身份：${this.deviceId.length > 0 ? `${this.deviceId}（HUKS 密钥已注册）` : '未注册（首次带签名确认时自动注册）'}`)
          .fontSize(10).fontColor(MUTED).width('100%').margin({ top: 10 })
        if (this.gatewayStatus.length > 0) {
          Text(this.gatewayStatus).fontSize(10).fontColor(this.settingsOk ? MUTED : RED)
            .lineHeight(16).width('100%').margin({ top: 10 })
        }
      }.width('100%').padding(20).backgroundColor(PANEL).borderRadius(18)
        .border({ width: 1, color: LINE }).alignItems(HorizontalAlign.Start).margin({ top: 14 })
    }
  }

  @Builder
  PlanPanel() {
    if (this.plan) {
      Column() {
        Text('02  Agent 行动计划').fontSize(16).fontColor(TEXT).fontWeight(FontWeight.Bold).width('100%')
        Row() {
          Text(this.plan.action).fontSize(11).fontColor(GREEN).fontWeight(FontWeight.Bold)
          Blank()
          Text(`${(this.plan.confidence * 100).toFixed(0)}%`).fontSize(11).fontColor(MUTED)
        }.width('100%').padding(14).margin({ top: 16 }).backgroundColor('#091A14').borderRadius(10)
        Text(`目标：${this.plan.target}`).fontSize(12).fontColor(TEXT).width('100%').margin({ top: 14 })
        Text(`工具：${this.plan.tool}`).fontSize(11).fontColor(MUTED).width('100%').margin({ top: 8 })
        Text(this.plan.summary).fontSize(11).fontColor(MUTED).lineHeight(18).width('100%').margin({ top: 8 })
      }.width('100%').padding(20).backgroundColor(PANEL).borderRadius(18)
        .border({ width: 1, color: LINE }).alignItems(HorizontalAlign.Start).margin({ top: 14 })
    }
  }

  @Builder
  DecisionPanel() {
    Column() {
      Text('03  安全裁决与工具执行').fontSize(16).fontColor(TEXT).fontWeight(FontWeight.Bold).width('100%')
      if (!this.decision) {
        Column() {
          Text('◇').fontSize(52).fontColor(GREEN)
          Text('等待 Agent 提交行动计划').fontSize(13).fontColor(MUTED).margin({ top: 14 })
          Text('PLAN → PASS / CONFIRM / BLOCK → TOOL').fontSize(9).fontColor(MUTED).margin({ top: 6 })
        }.width('100%').height(240).justifyContent(FlexAlign.Center)
      } else {
        Row() {
          Text(this.decision.verdict === 'PASS' ? '✓' : this.decision.verdict === 'CONFIRM' ? '!' : '×')
            .fontSize(26).fontColor(this.verdictColor()).width(46)
          Column() {
            Text('DECISION').fontSize(9).fontColor(MUTED)
            Text(this.decision.verdict).fontSize(25).fontColor(this.verdictColor()).fontWeight(FontWeight.Bold)
          }.alignItems(HorizontalAlign.Start)
          Blank()
          Text(this.decision.risk_score.toString()).fontSize(25).fontColor(this.verdictColor())
        }.width('100%').padding(16).margin({ top: 18 }).backgroundColor('#091A14').borderRadius(12)
        Progress({ value: this.decision.risk_score, total: 100, type: ProgressType.Linear })
          .color(this.verdictColor()).backgroundColor('#07130F').width('100%').margin({ top: 16 })
        Text(this.decision.explanation).fontSize(13).fontColor(TEXT).lineHeight(22)
          .width('100%').margin({ top: 16 })
        Flex({ wrap: FlexWrap.Wrap }) {
          ForEach(this.decision.reason_codes, (reason: string) => {
            Text(reason).fontSize(9).fontColor(MUTED).padding({ left: 8, right: 8, top: 5, bottom: 5 })
              .border({ width: 1, color: LINE }).borderRadius(6).margin({ right: 6, bottom: 6 })
          })
        }.width('100%').margin({ top: 14 })

        if (this.decision.requires_user_confirmation && this.resolution.length === 0) {
          Text(this.biometricAvailable
            ? '鸿蒙设备端授权：此操作会改变外部状态，确认执行前将调用系统身份认证（指纹/人脸/锁屏密码）。'
            : '鸿蒙设备端授权：此操作会改变外部状态，是否允许工具继续执行？（未检测到系统生物认证能力，使用按钮确认）')
            .fontSize(12).fontColor(TEXT).lineHeight(19).width('100%').margin({ top: 14, bottom: 12 })
          Row() {
            Button('拒绝').fontColor(TEXT).backgroundColor('#193329').layoutWeight(1)
              .enabled(!this.loading).onClick(() => this.resolveAgentTask(false))
            Button('确认执行').fontColor('#062218').backgroundColor(GREEN).layoutWeight(1)
              .margin({ left: 8 }).enabled(!this.loading).onClick(() => this.resolveAgentTask(true))
          }.width('100%')
        }

        if (this.execution) {
          Column() {
            Row() {
              Circle({ width: 8, height: 8 }).fill(this.executionColor())
              Text(this.execution.state).fontSize(11).fontColor(this.executionColor())
                .fontWeight(FontWeight.Bold).margin({ left: 7 })
            }.width('100%')
            Text(this.execution.message).fontSize(11).fontColor(TEXT).lineHeight(18)
              .width('100%').margin({ top: 8 })
            Text(`受控工具：${this.execution.tool}`).fontSize(9).fontColor(MUTED)
              .width('100%').margin({ top: 7 })
          }.width('100%').padding(13).backgroundColor('#091A14').borderRadius(10).margin({ top: 16 })
        }
      }
    }.width('100%').padding(20).backgroundColor(PANEL).borderRadius(18)
      .border({ width: 1, color: LINE }).alignItems(HorizontalAlign.Start).margin({ top: 14 })
  }

  build() {
    Column() {
      this.Header()
      Scroll() {
        Column() {
          Text('TRUSTED AGENT EXECUTION · PRIVACY FIRST').fontSize(10).fontColor(GREEN).letterSpacing(1.2)
            .width('100%').margin({ top: 18 })
          Text('让智能体先规划\n再安全执行').fontSize(30).fontColor(TEXT)
            .fontWeight(FontWeight.Bold).lineHeight(39).width('100%').margin({ top: 10, bottom: 8 })
          Text('自然语言任务被转换为工具行动；任何外部副作用都必须经过安全裁决。')
            .fontSize(12).fontColor(MUTED).lineHeight(19).width('100%').margin({ bottom: 22 })
          this.TaskPanel()
          this.SettingsPanel()
          this.PlanPanel()
          this.DecisionPanel()
          Text('智测万全 · 2026 鸿蒙赛道').fontSize(10).fontColor(MUTED)
            .width('100%').textAlign(TextAlign.Center).margin({ top: 26, bottom: 28 })
        }.width('100%').padding({ left: 16, right: 16 })
      }.layoutWeight(1).scrollBar(BarState.Off)
    }.width('100%').height('100%').backgroundColor(BG)
  }
}
