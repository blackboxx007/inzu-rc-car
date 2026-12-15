

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:bluetooth_serial_next/bluetooth_serial_next.dart';
import 'camera_screen.dart';

void main() {
  runApp(const InzuCarApp());
}

class InzuCarApp extends StatelessWidget {
  const InzuCarApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'INZU RC CAR',
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF080D18),
        colorScheme: const ColorScheme.dark(
          primary: Colors.cyanAccent,
          secondary: Colors.blueAccent,
        ),
      ),
      home: const CarHomePage(),
    );
  }
}

class CarHomePage extends StatefulWidget {
  const CarHomePage({super.key});

  @override
  State<CarHomePage> createState() => _CarHomePageState();
}

class _CarHomePageState extends State<CarHomePage> {
  final BluetoothSerial bluetooth = BluetoothSerial.instance;

  BluetoothSerialPort? port;
  List<BluetoothSerialDevice> devices = [];

  bool connected = false;
  bool loading = false;
  int speed = 180;
  String status = 'NOT CONNECTED';

  Future<void> loadDevices() async {
    setState(() {
      loading = true;
      status = 'CHECKING BLUETOOTH...';
    });

    try {
      if (!await bluetooth.requestPermissions()) {
        throw Exception('Bluetooth permission denied');
      }

      if (!await bluetooth.requestEnable()) {
        throw Exception('Please enable Bluetooth');
      }

      final found = await bluetooth.bondedDevices();

      if (!mounted) return;

      setState(() {
        devices = found;
        status = found.isEmpty
            ? 'NO PAIRED DEVICES'
            : 'SELECT YOUR HC-05';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => status = 'ERROR: $e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> connectDevice(BluetoothSerialDevice device) async {
    setState(() {
      loading = true;
      status = 'CONNECTING...';
    });

    try {
      await port?.close();

      port = await bluetooth.open(
        device.address,
        timeout: const Duration(seconds: 20),
      );

      if (!mounted) return;

      setState(() {
        connected = true;
        status = 'CONNECTED TO ${device.name ?? "DEVICE"}';
      });

      port!.closed.then((_) {
        if (!mounted) return;
        setState(() {
          connected = false;
          status = 'CONNECTION LOST';
        });
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        connected = false;
        status = 'CONNECTION FAILED: $e';
      });
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> sendCommand(String command) async {
    if (!connected || port == null || !port!.isOpen) return;

    try {
      await port!.writeText(command);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        connected = false;
        status = 'BLUETOOTH ERROR';
      });
    }
  }

  Future<void> disconnect() async {
    await sendCommand('S');
    await port?.close();
    port = null;

    if (!mounted) return;

    setState(() {
      connected = false;
      status = 'DISCONNECTED';
    });
  }

  Widget controlButton(
    String label,
    IconData icon,
    String command,
  ) {
    return GestureDetector(
      onTapDown: (_) => sendCommand(command),
      onTapUp: (_) => sendCommand('S'),
      onTapCancel: () => sendCommand('S'),
      child: Container(
        width: 88,
        height: 76,
        decoration: BoxDecoration(
          color: const Color(0xFF17243A),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: Colors.cyanAccent,
            width: 1.2,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.cyanAccent, size: 30),
            const SizedBox(height: 5),
            Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    port?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'INZU RC CAR',
          style: TextStyle(
            color: Colors.cyanAccent,
            fontWeight: FontWeight.bold,
            letterSpacing: 2,
          ),
        ),
        centerTitle: true,
        backgroundColor: const Color(0xFF101A2B),
        actions: [
          IconButton(
            tooltip: 'Live Camera',
            icon: const Icon(
              Icons.videocam,
              color: Colors.cyanAccent,
            ),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const CameraScreen(),
                ),
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: Column(
            children: [
              const Icon(
                Icons.directions_car,
                size: 75,
                color: Colors.cyanAccent,
              ),
              const SizedBox(height: 10),
              const Text(
                'BLUETOOTH CONTROL SYSTEM',
                style: TextStyle(
                  color: Colors.white70,
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: 20),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF142239),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Column(
                  children: [
                    Icon(
                      connected
                          ? Icons.bluetooth_connected
                          : Icons.bluetooth_disabled,
                      color: connected
                          ? Colors.greenAccent
                          : Colors.redAccent,
                      size: 35,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      status,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 18),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: loading ? null : loadDevices,
                  icon: const Icon(Icons.bluetooth_searching),
                  label: const Text('FIND PAIRED DEVICES'),
                ),
              ),

              if (devices.isNotEmpty)
                Container(
                  margin: const EdgeInsets.only(top: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF142239),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: devices.map((device) {
                      return ListTile(
                        leading: const Icon(
                          Icons.bluetooth,
                          color: Colors.cyanAccent,
                        ),
                        title: Text(device.name ?? 'Unknown device'),
                        subtitle: Text(device.address),
                        trailing: IconButton(
                          icon: const Icon(
                            Icons.link,
                            color: Colors.cyanAccent,
                          ),
                          onPressed: loading
                              ? null
                              : () => connectDevice(device),
                        ),
                      );
                    }).toList(),
                  ),
                ),

              const SizedBox(height: 24),

              const Text(
                'MOVEMENT CONTROLS',
                style: TextStyle(
                  color: Colors.cyanAccent,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2,
                ),
              ),

              const SizedBox(height: 18),

              controlButton(
                'FORWARD',
                Icons.arrow_upward,
                'F',
              ),

              const SizedBox(height: 10),

              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  controlButton('LEFT', Icons.arrow_back, 'L'),
                  const SizedBox(width: 12),

                  GestureDetector(
                    onTap: () => sendCommand('S'),
                    child: Container(
                      width: 88,
                      height: 76,
                      decoration: BoxDecoration(
                        color: Colors.red.shade900,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: Colors.redAccent),
                      ),
                      child: const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.stop_circle,
                            color: Colors.white,
                            size: 30,
                          ),
                          Text(
                            'STOP',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(width: 12),
                  controlButton('RIGHT', Icons.arrow_forward, 'R'),
                ],
              ),

              const SizedBox(height: 10),

              controlButton(
                'BACKWARD',
                Icons.arrow_downward,
                'B',
              ),

              const SizedBox(height: 25),

              const Text(
                'MOTOR SPEED',
                style: TextStyle(
                  color: Colors.cyanAccent,
                  fontWeight: FontWeight.bold,
                ),
              ),

              Slider(
                value: speed.toDouble(),
                min: 0,
                max: 255,
                divisions: 255,
                label: speed.toString(),
                activeColor: Colors.cyanAccent,
                onChanged: connected
                    ? (value) => setState(() => speed = value.round())
                    : null,
                onChangeEnd: (value) {
                  sendCommand('V${value.round()}');
                },
              ),

              Text(
                '$speed / 255',
                style: const TextStyle(color: Colors.white70),
              ),

              const SizedBox(height: 20),

              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: connected ? disconnect : null,
                  icon: const Icon(Icons.bluetooth_disabled),
                  label: const Text('DISCONNECT'),
                ),
              ),

              const SizedBox(height: 15),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF16415A),
                    foregroundColor: Colors.cyanAccent,
                    padding: const EdgeInsets.all(15),
                  ),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const CameraScreen(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.videocam),
                  label: const Text('OPEN LIVE CAMERA'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
