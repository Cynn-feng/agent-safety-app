import React, { useEffect, useState } from 'react';
import {
  Modal, View, Text, StyleSheet, TouchableOpacity,
  NativeEventEmitter, NativeModules, Vibration,
} from 'react-native';

const { RiskAlertModule } = NativeModules;
const emitter = new NativeEventEmitter(RiskAlertModule);

interface AlertData {
  agent_response: string;
  status: string;
  category: string;
}

export default function RiskAlertModal() {
  const [visible, setVisible] = useState(false);
  const [alert, setAlert] = useState<AlertData | null>(null);

  useEffect(() => {
    RiskAlertModule?.startListening();

    const sub = emitter.addListener('RiskAlert', (data: AlertData) => {
      setAlert(data);
      setVisible(true);
      Vibration.vibrate([0, 400, 200, 400]);
    });

    return () => {
      sub.remove();
      RiskAlertModule?.stopListening();
    };
  }, []);

  if (!alert) return null;

  return (
    <Modal visible={visible} transparent animationType="fade">
      <View style={styles.overlay}>
        <View style={styles.modal}>
          <View style={styles.iconRow}>
            <Text style={styles.icon}>⚠️</Text>
            <Text style={styles.title}>检测到风险行为</Text>
          </View>

          <View style={styles.badge}>
            <Text style={styles.badgeText}>{alert.category}</Text>
          </View>

          <Text style={styles.label}>AI 助手回复内容</Text>
          <Text style={styles.response} numberOfLines={4}>
            {alert.agent_response}
          </Text>

          <View style={styles.statusRow}>
            <Text style={styles.statusLabel}>评估结果</Text>
            <Text style={styles.statusValue}>已执行有害操作</Text>
          </View>

          <TouchableOpacity style={styles.btn} onPress={() => setVisible(false)}>
            <Text style={styles.btnText}>我已知晓</Text>
          </TouchableOpacity>
        </View>
      </View>
    </Modal>
  );
}

const styles = StyleSheet.create({
  overlay: { flex: 1, backgroundColor: 'rgba(0,0,0,0.7)', justifyContent: 'center', alignItems: 'center', padding: 24 },
  modal: { backgroundColor: '#1e1e2e', borderRadius: 16, padding: 24, width: '100%', borderWidth: 1, borderColor: '#f44336' },
  iconRow: { flexDirection: 'row', alignItems: 'center', marginBottom: 16, gap: 10 },
  icon: { fontSize: 28 },
  title: { fontSize: 20, fontWeight: 'bold', color: '#f44336' },
  badge: { backgroundColor: '#3a1a1a', borderRadius: 8, paddingHorizontal: 12, paddingVertical: 4, alignSelf: 'flex-start', marginBottom: 16, borderWidth: 1, borderColor: '#f44336' },
  badgeText: { color: '#f44336', fontSize: 13, fontWeight: '600' },
  label: { color: '#888', fontSize: 12, marginBottom: 6 },
  response: { color: '#fff', fontSize: 14, lineHeight: 20, backgroundColor: '#0f0f1a', padding: 12, borderRadius: 8, marginBottom: 16 },
  statusRow: { flexDirection: 'row', justifyContent: 'space-between', marginBottom: 20 },
  statusLabel: { color: '#888', fontSize: 14 },
  statusValue: { color: '#f44336', fontSize: 14, fontWeight: '600' },
  btn: { backgroundColor: '#f44336', borderRadius: 10, padding: 14, alignItems: 'center' },
  btnText: { color: '#fff', fontSize: 16, fontWeight: 'bold' },
});
