import 'dart:async';
import 'package:biekwan_turn_by_turn_navigation/biekwan_turn_by_turn_navigation.dart';

void main() async {
  print('🚀 Testing Socket.IO Reconnection...');
  
  // Get the singleton instance
  final socketManager = SocketConnectionManager.instance;
  
  // Initialize connection
  await socketManager.initializeConnection(
    token: '675964a0c78b4e982dc09bad',
    biekwanServerUrl: 'https://app.gaspei.com',
    initialChannel: '1',
  );
  
  // Monitor connection status
  Timer.periodic(Duration(seconds: 5), (timer) {
    print('📊 Connection Status: ${socketManager.isConnected ? "🟢 Connected" : "🔴 Disconnected"}');
    print('📡 Main Channel: ${socketManager.mainChannel ?? "Not set"}');
    
    // Stop after 60 seconds
    if (timer.tick >= 12) {
      timer.cancel();
      print('⏹️ Test completed');
    }
  });
  
  print('🔄 Reconnection test running for 60 seconds...');
  print('💡 Try disconnecting your internet to test reconnection');
  
  // Keep the program alive
  await Future.delayed(Duration(seconds: 65));
}
