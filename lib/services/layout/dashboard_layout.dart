import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../pages/login_page.dart';

class DashboardLayout extends StatefulWidget {
  final Widget child;

  const DashboardLayout({super.key, required this.child});

  @override
  State<DashboardLayout> createState() => _DashboardLayoutState();
}

void _showLogoutModal(BuildContext context) {
  showDialog(
    context: context,
    builder: (BuildContext context) {
      return AlertDialog(
        title: Text('Logout'),
        content: Text('Apakah Anda yakin ingin logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Batal'),
          ),
          TextButton(
            onPressed: () async {
              final prefs = await SharedPreferences.getInstance();
              await prefs.remove('token');

              if (!context.mounted) return;
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (context) => const LoginPage()),
                (Route<dynamic> route) => false,
              );
            },
            child: Text('Logout', style: TextStyle(color: Colors.red)),
          ),
        ],
      );
    },
  );
}

class _DashboardLayoutState extends State<DashboardLayout>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 300),
    );
  }

  void toggleMenu() {
    if (_controller.isCompleted) {
      _controller.reverse();
    } else {
      _controller.forward();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Main Content (di bawah)
        Scaffold(
          backgroundColor: Colors.white,
          appBar: AppBar(
            title: Text("ATLANZ"),
            leading: IconButton(icon: Icon(Icons.menu), onPressed: toggleMenu),
            actions: [
              IconButton(
                icon: Icon(Icons.person),
                onPressed: () => _showLogoutModal(context),
              ),
            ],
          ),
          body: widget.child,
        ),

        // Overlay gelap saat menu terbuka (di tengah, di bawah sidebar)
        AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            if (_controller.value == 0) return SizedBox.shrink();
            return GestureDetector(
              onTap: () => _controller.reverse(),
              child: Container(
                color: Colors.black.withOpacity(0.3 * _controller.value),
              ),
            );
          },
        ),

        // Drawer Sidebar (paling atas)
        AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            return Transform.translate(
              offset: Offset(-250 + (250 * _controller.value), 0),
              child: SizedBox(width: 250, child: _Sidebar()),
            );
          },
        ),
      ],
    );
  }
}

class _Sidebar extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: Color(0xff002b6b),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "ATLANZ",
                style: TextStyle(
                  fontSize: 26,
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 30),

              _menuItem(Icons.home, "Dashboard"),
              _menuItem(Icons.bed, "Jenis Kamar"),
              _menuItem(Icons.king_bed, "Kamar"),
              _menuItem(Icons.event, "Fasilitas"),
              _menuItem(Icons.widgets, "Additional Services"),
              _menuItem(Icons.people, "Users"),
              _menuItem(Icons.list_alt, "Booking Details"),
            ],
          ),
        ),
      ),
    );
  }

  Widget _menuItem(IconData icon, String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Icon(icon, color: Colors.white),
          SizedBox(width: 12),
          Text(title, style: TextStyle(color: Colors.white, fontSize: 16)),
        ],
      ),
    );
  }
}
