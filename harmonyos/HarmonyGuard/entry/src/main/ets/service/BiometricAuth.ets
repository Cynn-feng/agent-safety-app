import { userAuth } from '@kit.UserAuthenticationKit';

// 系统级身份认证结果：CONFIRM 场景的设备端“本人在场”证明。
// method 取值：system_biometric（指纹/人脸/锁屏密码通过）、
// unavailable（设备不支持或未录入，调用方应回退为按钮确认）、
// failed（用户取消或认证失败，任务保持待确认，不得执行）。
export interface BiometricAuthResult {
  success: boolean;
  method: string;
  message: string;
}

// 基于 @kit.UserAuthenticationKit（userIAM）的系统认证封装。
// 注意：若 DevEco 提示 getUserAuthInstance 旧签名为弃用接口，可按 IDE 快速修复
// 迁移到 AuthParam/WidgetParam 新签名（API 18+，行为等价），不影响本类对外契约。
export class BiometricAuth {
  // 检测当前设备是否具备系统身份认证能力（指纹 / 人脸 / 锁屏密码任一即可）。
  static checkAvailable(): boolean {
    const authTypes: userAuth.UserAuthType[] = [
      userAuth.UserAuthType.FINGERPRINT,
      userAuth.UserAuthType.FACE,
      userAuth.UserAuthType.PIN
    ];
    for (const authType of authTypes) {
      try {
        const status = userAuth.getAvailableStatus(authType, userAuth.AuthTrustLevel.ATL2);
        if (status === userAuth.UserAuthResultCode.SUCCESS) {
          return true;
        }
      } catch (error) {
        // 该认证类型硬件不存在，继续检查下一种。
      }
    }
    return false;
  }

  // 拉起系统认证弹窗。任何结果都经 Promise 返回，绝不抛出中断主流程。
  static authenticate(reason: string): Promise<BiometricAuthResult> {
    return new Promise<BiometricAuthResult>((resolve) => {
      let authInstance: userAuth.UserAuthInstance | null = null;
      try {
        const challenge = new Uint8Array(16);
        for (let i = 0; i < challenge.length; i++) {
          challenge[i] = Math.floor(Math.random() * 256);
        }
        const widgetParam: userAuth.WidgetParam = {
          title: 'HarmonyGuard 高风险操作确认'
        };
        authInstance = userAuth.getUserAuthInstance(
          challenge,
          [userAuth.UserAuthType.FINGERPRINT, userAuth.UserAuthType.FACE, userAuth.UserAuthType.PIN],
          userAuth.AuthTrustLevel.ATL2,
          widgetParam
        );
        authInstance.on('result', {
          onResult: (result: userAuth.UserAuthResult) => {
            try {
              authInstance?.off('result');
            } catch (_) {
              // 实例已释放时无需重复注销。
            }
            if (result.result === userAuth.UserAuthResultCode.SUCCESS) {
              resolve({ success: true, method: 'system_biometric', message: '系统身份认证通过' });
            } else {
              resolve({ success: false, method: 'failed', message: `系统身份认证未完成（结果码 ${result.result}）` });
            }
          }
        });
        authInstance.start();
      } catch (error) {
        resolve({ success: false, method: 'unavailable', message: '当前设备不支持系统身份认证' });
      }
    });
  }
}
