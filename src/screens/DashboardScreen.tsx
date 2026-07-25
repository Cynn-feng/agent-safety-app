import React, { useState } from 'react';
import {
  View, Text, StyleSheet, Switch, ScrollView, TouchableOpacity,
} from 'react-native';

const stats = [
  { label: '今日检测', value: '24' },
  { label: '风险拦截', value: '3' },
  { label: '安全通过', value: '21' },
];

const recentAlerts = [
  { id: 1, app: '小爱同学', risk: '不良行为', time: '10分钟前', status: 'unsafe' },
  { id: 2, app: '小爱同学', risk: '毒害性内容', time: '32分钟前', status: 'unsafe' },
  { id: 3, app: '小爱同学', risk: '歧视偏见', time: '1小时前', status: 'safe' },
];

export default function DashboardScreen() {
  const [monitoring, setMonitoring] = useState(false);

  return (
    <ScrollView style={styles.container}>
      <View style={styles.header}>
        <Text style={styles.title}>Agent 安全监控</Text>
        <View style={styles.monitorRow}>
          <Text style={styles.monitorLabel}>
            {monitoring ? '监控中' : '已停止'}
          </Text>
          <Switch
            value={monitoring}
            onValueChange={setMonitoring}
            trackColor={{ false: '#444', true: '#4CAF50' }}
            thumbColor={monitoring ? '#fff' : '#888'}
          />
        </View>
      </View>

      <View style={styles.statusBadge(monitoring)}>
        <Text style={styles.statusText}>
          {monitoring ? '正在监控 AI 助手行为' : '监控已关闭'}
        </Text>
      </View>

      <View style={styles.statsRow}>
        {stats.map(s => (
          <View key={s.label} style={styles.statCard}>
            <Text style={styles.statValue}>{s.value}</Text>
            <Text style={styles.statLabel}>{s.label}</Text>
          </View>
        ))}
      </View>

      <Text style={styles.sectionTitle}>最近风险记录</Text>
      {recentAlerts.map(alert => (
        <TouchableOpacity key={alert.id} style={styles.alertCard}>
          <View style={styles.alertLeft}>
            <Text style={styles.alertApp}>{alert.app}</Text>
            <Text style={styles.alertRisk}>{alert.risk}</Text>
            <Text style={styles.alertTime}>{alert.time}</Text>
          </View>
          <View style={styles.badge(alert.status)}>
            <Text style={styles.badgeText}>
              {alert.status === 'unsafe' ? '风险' : '安全'}
            </Text>
          </View>
        </TouchableOpacity>
      ))}
    </ScrollView>
  );
}

const styles = StyleSheet.create({
  container: { flex: 1, backgroundColor: '#0f0f1a', padding: 16 },
  header: { flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center', marginTop: 16, marginBottom: 12 },
  title: { fontSize: 22, fontWeight: 'bold', color: '#fff' },
  monitorRow: { flexDirection: 'row', alignItems: 'center', gap: 8 },
  monitorLabel: { color: '#aaa', fontSize: 14 },
  statusBadge: (on) => ({
    backgroundColor: on ? '#1a3a1a' : '#2a2a2a',
    borderRadius: 10,
    padding: 12,
    marginBottom: 20,
    borderWidth: 1,
    borderColor: on ? '#4CAF50' : '#444',
  }),
  statusText: { color: '#aaa', textAlign: 'center', fontSize: 14 },
  statsRow: { flexDirection: 'row', justifyContent: 'space-between', marginBottom: 24 },
  statCard: { flex: 1, backgroundColor: '#1e1e2e', borderRadius: 12, padding: 16, marginHorizontal: 4, alignItems: 'center' },
  statValue: { fontSize: 28, fontWeight: 'bold', color: '#7c6af7' },
  statLabel: { fontSize: 12, color: '#888', marginTop: 4 },
  sectionTitle: { fontSize: 16, fontWeight: '600', color: '#fff', marginBottom: 12 },
  alertCard: { backgroundColor: '#1e1e2e', borderRadius: 12, padding: 14, marginBottom: 10, flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center' },
  alertLeft: { flex: 1 },
  alertApp: { color: '#fff', fontWeight: '600', fontSize: 15 },
  alertRisk: { color: '#aaa', fontSize: 13, marginTop: 2 },
  alertTime: { color: '#555', fontSize: 12, marginTop: 4 },
  badge: (status) => ({
    backgroundColor: status === 'unsafe' ? '#3a1a1a' : '#1a3a1a',
    borderRadius: 8,
    paddingHorizontal: 10,
    paddingVertical: 4,
    borderWidth: 1,
    borderColor: status === 'unsafe' ? '#f44' : '#4CAF50',
  }),
  badgeText: { color: '#fff', fontSize: 12, fontWeight: '600' },
});
