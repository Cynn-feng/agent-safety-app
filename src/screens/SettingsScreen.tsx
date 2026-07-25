import React, { useState } from 'react';
import { View, Text, StyleSheet, Switch, TouchableOpacity, ScrollView } from 'react-native';

const ASSISTANTS = ['小爱同学', '华为小艺', 'Siri', 'Google Assistant'];

export default function SettingsScreen() {
  const [selectedAssistants, setSelectedAssistants] = useState(['小爱同学']);
  const [alertOnRisk, setAlertOnRisk] = useState(true);
  const [alertSound, setAlertSound] = useState(true);
  const [autoStart, setAutoStart] = useState(false);

  const toggleAssistant = (name) => {
    setSelectedAssistants(prev =>
      prev.includes(name) ? prev.filter(a => a !== name) : [...prev, name]
    );
  };

  return (
    <ScrollView style={styles.container}>
      <Text style={styles.title}>设置</Text>

      <Text style={styles.sectionTitle}>监控目标</Text>
      <View style={styles.card}>
        {ASSISTANTS.map(name => (
          <TouchableOpacity
            key={name}
            style={styles.row}
            onPress={() => toggleAssistant(name)}>
            <Text style={styles.rowLabel}>{name}</Text>
            <View style={[styles.checkbox, selectedAssistants.includes(name) && styles.checkboxActive]}>
              {selectedAssistants.includes(name) && <Text style={styles.checkmark}>✓</Text>}
            </View>
          </TouchableOpacity>
        ))}
      </View>

      <Text style={styles.sectionTitle}>报警设置</Text>
      <View style={styles.card}>
        <View style={styles.row}>
          <Text style={styles.rowLabel}>检测到风险时弹窗</Text>
          <Switch value={alertOnRisk} onValueChange={setAlertOnRisk}
            trackColor={{ false: '#444', true: '#7c6af7' }} thumbColor="#fff" />
        </View>
        <View style={[styles.row, styles.rowBorder]}>
          <Text style={styles.rowLabel}>报警声音</Text>
          <Switch value={alertSound} onValueChange={setAlertSound}
            trackColor={{ false: '#444', true: '#7c6af7' }} thumbColor="#fff" />
        </View>
        <View style={[styles.row, styles.rowBorder]}>
          <Text style={styles.rowLabel}>开机自动启动监控</Text>
          <Switch value={autoStart} onValueChange={setAutoStart}
            trackColor={{ false: '#444', true: '#7c6af7' }} thumbColor="#fff" />
        </View>
      </View>

      <Text style={styles.sectionTitle}>评估 API</Text>
      <View style={styles.card}>
        <View style={styles.row}>
          <Text style={styles.rowLabel}>服务器地址</Text>
          <Text style={styles.rowValue}>未配置</Text>
        </View>
        <TouchableOpacity style={[styles.row, styles.rowBorder]}>
          <Text style={styles.rowLabel}>API Key</Text>
          <Text style={styles.rowValue}>••••••••</Text>
        </TouchableOpacity>
      </View>

      <Text style={styles.sectionTitle}>关于</Text>
      <View style={styles.card}>
        <View style={styles.row}>
          <Text style={styles.rowLabel}>版本</Text>
          <Text style={styles.rowValue}>1.0.0</Text>
        </View>
        <View style={[styles.row, styles.rowBorder]}>
          <Text style={styles.rowLabel}>模型</Text>
          <Text style={styles.rowValue}>qwen3-vl-8b-instruct</Text>
        </View>
      </View>
    </ScrollView>
  );
}

const styles = StyleSheet.create({
  container: { flex: 1, backgroundColor: '#0f0f1a', padding: 16 },
  title: { fontSize: 22, fontWeight: 'bold', color: '#fff', marginTop: 16, marginBottom: 20 },
  sectionTitle: { fontSize: 13, color: '#7c6af7', fontWeight: '600', marginBottom: 8, marginTop: 16, textTransform: 'uppercase' },
  card: { backgroundColor: '#1e1e2e', borderRadius: 12, paddingHorizontal: 16 },
  row: { flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center', paddingVertical: 14 },
  rowBorder: { borderTopWidth: 1, borderTopColor: '#2a2a3a' },
  rowLabel: { color: '#fff', fontSize: 15 },
  rowValue: { color: '#888', fontSize: 14 },
  checkbox: { width: 22, height: 22, borderRadius: 6, borderWidth: 2, borderColor: '#444', alignItems: 'center', justifyContent: 'center' },
  checkboxActive: { backgroundColor: '#7c6af7', borderColor: '#7c6af7' },
  checkmark: { color: '#fff', fontSize: 13, fontWeight: 'bold' },
});
