import 'dart:io';
import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

class MdmService {
  String? _executablePath;

  // 初始化：将资源文件释放到本地磁盘
  Future<void> init() async {
    final dir = await getApplicationSupportDirectory();
    String filename = Platform.isWindows ? 'mdm_agent_win.exe' : 'mdm_agent_mac';
    File file = File(p.join(dir.path, filename));

    // 如果文件不存在或需要更新，则从 assets 复制
    if (!await file.exists()) {
      final data = await rootBundle.load('assets/executables/$filename');
      final bytes = data.buffer.asUint8List();
      await file.writeAsBytes(bytes);

      // macOS/Linux 需要赋予执行权限 (chmod +x)
      if (!Platform.isWindows) {
        await Process.run('chmod', ['+x', file.path]);
      }
    }
    _executablePath = file.path;
  }

  // 调用功能
  Future<Map<String, dynamic>> getDeviceInfo() async {
    if (_executablePath == null) await init();

    try {
      // 执行命令: ./mdm_agent_mac info
      final result = await Process.run(_executablePath!, ['info']);

      if (result.exitCode == 0) {
        // 解析 Python 输出的 JSON
        // result.stdout 包含了 print() 的内容
        String output = result.stdout.toString().trim();
        return jsonDecode(output);
      } else {
        return {"status": "error", "message": "Process failed: ${result.stderr}"};
      }
    } catch (e) {
      return {"status": "error", "message": e.toString()};
    }
  }
}