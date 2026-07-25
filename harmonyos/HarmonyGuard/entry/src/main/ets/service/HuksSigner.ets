import { huks } from '@kit.UniversalKeystoreKit';
import { util } from '@kit.ArkTS';

// 设备签名证明：随确认请求上送，网关验签后把 device_id 写入审计链。
// 字段名与后端 devices.build_signed_payload 的契约保持一致。
export interface DeviceProof {
  public_key: string;
  signature: string;
  signed_at: string;
}

const KEY_ALIAS: string = 'harmonyguard_device_signing_key';

// 签名载荷只含 ASCII（版本号 / task_ 前缀十六进制 / approve|reject / ISO 时间戳），
// 因此可以直接按字符编码，不依赖 TextEncoder。
function asciiToBytes(text: string): Uint8Array {
  const bytes = new Uint8Array(text.length);
  for (let i = 0; i < text.length; i++) {
    bytes[i] = text.charCodeAt(i) & 0x7F;
  }
  return bytes;
}

function toBase64(data: Uint8Array): string {
  const helper = new util.Base64Helper();
  return helper.encodeToStringSync(data);
}

function keyGenOptions(): huks.HuksOptions {
  return {
    properties: [
      { tag: huks.HuksTag.HUKS_TAG_ALGORITHM, value: huks.HuksKeyAlg.HUKS_ALG_ECC },
      { tag: huks.HuksTag.HUKS_TAG_KEY_SIZE, value: huks.HuksKeySize.HUKS_ECC_KEY_SIZE_256 },
      {
        tag: huks.HuksTag.HUKS_TAG_PURPOSE,
        value: huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_SIGN | huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_VERIFY
      },
      { tag: huks.HuksTag.HUKS_TAG_DIGEST, value: huks.HuksKeyDigest.HUKS_DIGEST_SHA256 }
    ]
  };
}

function signOptions(payload: Uint8Array): huks.HuksOptions {
  return {
    properties: [
      { tag: huks.HuksTag.HUKS_TAG_ALGORITHM, value: huks.HuksKeyAlg.HUKS_ALG_ECC },
      { tag: huks.HuksTag.HUKS_TAG_PURPOSE, value: huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_SIGN },
      { tag: huks.HuksTag.HUKS_TAG_KEY_SIZE, value: huks.HuksKeySize.HUKS_ECC_KEY_SIZE_256 },
      { tag: huks.HuksTag.HUKS_TAG_DIGEST, value: huks.HuksKeyDigest.HUKS_DIGEST_SHA256 }
    ],
    inData: payload
  };
}

// HUKS 设备签名封装：ECC P-256 密钥对在安全硬件内生成，私钥永不可导出。
// 任何一步失败都返回 null，由调用方回退为无签名确认路径，绝不中断主流程。
export class HuksSigner {
  // 首次使用时生成设备密钥并导出公钥（X.509 DER，base64）。
  static async ensureDeviceKey(): Promise<string | null> {
    try {
      const exists = await huks.hasKeyItem(KEY_ALIAS, keyGenOptions());
      if (!exists) {
        await huks.generateKeyItem(KEY_ALIAS, keyGenOptions());
      }
      const exported = await huks.exportKeyItem(KEY_ALIAS, keyGenOptions());
      if (!exported.outData || exported.outData.length === 0) {
        return null;
      }
      return toBase64(exported.outData);
    } catch (error) {
      return null;
    }
  }

  // 对确认载荷签名。载荷格式与后端 devices.build_signed_payload 完全一致。
  static async signConfirmation(taskId: string, approved: boolean): Promise<DeviceProof | null> {
    const publicKey = await HuksSigner.ensureDeviceKey();
    if (publicKey === null) {
      return null;
    }
    const signedAt = new Date().toISOString();
    const payload = `HARMONYGUARD-DEVICE-v1\n${taskId}\n${approved ? 'approve' : 'reject'}\n${signedAt}`;
    try {
      const initResult = await huks.initSession(KEY_ALIAS, signOptions(asciiToBytes(payload)));
      const finishResult = await huks.finishSession(initResult.handle, signOptions(asciiToBytes(payload)));
      if (!finishResult.outData || finishResult.outData.length === 0) {
        return null;
      }
      return {
        public_key: publicKey,
        signature: toBase64(finishResult.outData),
        signed_at: signedAt
      };
    } catch (error) {
      return null;
    }
  }
}
