import React from 'react';
import { NavigationContainer } from '@react-navigation/native';
import { createBottomTabNavigator } from '@react-navigation/bottom-tabs';
import { Text } from 'react-native';
import RiskAlertModal from './src/components/RiskAlertModal';

import DashboardScreen from './src/screens/DashboardScreen';
import RecordsScreen from './src/screens/RecordsScreen';
import SettingsScreen from './src/screens/SettingsScreen';

const Tab = createBottomTabNavigator();

const icons: Record<string, string> = { '监控': '🛡️', '记录': '📋', '设置': '⚙️' };

export default function App() {
  return (
    <NavigationContainer>
      <Tab.Navigator
        screenOptions={({ route }) => ({
          headerShown: false,
          tabBarIcon: () => <Text style={{ fontSize: 20 }}>{icons[route.name]}</Text>,
          tabBarStyle: { backgroundColor: '#1e1e2e', borderTopColor: '#2a2a3a' },
          tabBarActiveTintColor: '#7c6af7',
          tabBarInactiveTintColor: '#555',
        })}>
        <Tab.Screen name="监控" component={DashboardScreen} />
        <Tab.Screen name="记录" component={RecordsScreen} />
        <Tab.Screen name="设置" component={SettingsScreen} />
      </Tab.Navigator>
      <RiskAlertModal />
    </NavigationContainer>
  );
}
