/// Mode simulasi server untuk demo state UI (belum ada backend nyata).
/// TODO(api): ganti dengan klien HTTP ke endpoint M2 saat backend siap.
enum SimMode { normal, offline, timeout, conflict, error }

class SimServer {
  static SimMode mode = SimMode.normal;
  static String label(SimMode m) {
    switch (m) {
      case SimMode.normal:
        return 'Normal (server sukses)';
      case SimMode.offline:
        return 'Offline (tanpa koneksi)';
      case SimMode.timeout:
        return 'Timeout (balasan hilang)';
      case SimMode.conflict:
        return 'Conflict (sudah ditandai di perangkat lain)';
      case SimMode.error:
        return 'Error server';
    }
  }
}
