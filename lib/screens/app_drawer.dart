import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';

import '../config/api_config.dart';
import '../providers/auth_provider.dart';

/// Drawer aligné sur le frontend : Accueil, Annonces, puis selon rôle
/// Mon tableau de bord, Mon panier (client), Vendre / Crédits / Mes annonces (vendeur), Admin (admin), Déconnexion.
class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  static String _roleLabel(String role) {
    switch (role) {
      case 'ADMIN':
        return 'Administrateur';
      case 'VENDEUR':
        return 'Vendeur';
      case 'USER':
        return 'Client';
      default:
        return role;
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;

    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          if (user != null)
            InkWell(
              onTap: () {
                Navigator.pop(context);
                context.push('/profile');
              },
              child: DrawerHeader(
                decoration: const BoxDecoration(color: Colors.teal),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    CircleAvatar(
                      radius: 28,
                      backgroundColor: Colors.white24,
                      backgroundImage: (user.avatarPath != null && user.avatarPath!.isNotEmpty)
                          ? NetworkImage(imageUrlFor(user.avatarPath))
                          : null,
                      child: (user.avatarPath == null || user.avatarPath!.isEmpty)
                          ? Text(
                              (user.firstName?.isNotEmpty == true && user.lastName?.isNotEmpty == true)
                                  ? '${user.firstName!.substring(0, 1)}${user.lastName!.substring(0, 1)}'.toUpperCase()
                                  : (user.email.isNotEmpty ? user.email.substring(0, 1).toUpperCase() : '?'),
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                            )
                          : null,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      user.displayName,
                      style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    Text(
                      user.email,
                      style: const TextStyle(color: Colors.white70, fontSize: 14),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _roleLabel(user.role),
                      style: TextStyle(color: Colors.teal.shade100, fontSize: 12),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Appuyez pour modifier le profil',
                      style: TextStyle(color: Colors.teal.shade100, fontSize: 11),
                    ),
                  ],
                ),
              ),
            )
          else
            DrawerHeader(
              decoration: const BoxDecoration(color: Colors.teal),
              child: Center(
                child: Image.asset(
                  'web/icons/logo_vendit.png',
                  height: 48,
                  fit: BoxFit.contain,
                  color: Colors.white,
                  colorBlendMode: BlendMode.srcIn,
                  errorBuilder: (_, __, ___) => const Text(
                    'Vendit',
                    style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ),
          ListTile(
            leading: const Icon(Icons.home),
            title: const Text('Accueil'),
            onTap: () {
              Navigator.pop(context);
              context.go('/home');
            },
          ),
          ListTile(
            leading: const Icon(Icons.list_alt),
            title: const Text('Annonces'),
            onTap: () {
              Navigator.pop(context);
              context.go('/catalogue');
            },
          ),
          if (auth.isAuthenticated) ...[
            const Divider(),
            ListTile(
              leading: const Icon(Icons.dashboard),
              title: const Text('Mon tableau de bord'),
              onTap: () {
                Navigator.pop(context);
                context.go('/dashboard');
              },
            ),
            if (user?.role == 'USER')
              ListTile(
                leading: const Icon(Icons.shopping_cart),
                title: const Text('Mon panier'),
                onTap: () {
                  Navigator.pop(context);
                  context.go('/cart');
                },
              ),
            if (user != null && (user.isVendeur || user.isAdmin)) ...[
              ListTile(
                leading: const Icon(Icons.add_circle),
                title: const Text('Vendre un article'),
                onTap: () {
                  Navigator.pop(context);
                  context.go('/vendre');
                },
              ),
              ListTile(
                leading: const Icon(Icons.credit_card),
                title: const Text('Acheter des crédits'),
                onTap: () {
                  Navigator.pop(context);
                  context.go('/credits');
                },
              ),
              ListTile(
                leading: const Icon(Icons.list),
                title: const Text('Mes annonces'),
                onTap: () {
                  Navigator.pop(context);
                  context.go('/my-annonces');
                },
              ),
            ],
            if (user?.isAdmin == true)
              ListTile(
                leading: const Icon(Icons.admin_panel_settings),
                title: const Text('Administration'),
                onTap: () {
                  Navigator.pop(context);
                  context.go('/admin');
                },
              ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.logout),
              title: const Text('Déconnexion'),
              onTap: () {
                Navigator.pop(context);
                showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Déconnexion'),
                    content: const Text('Voulez-vous vraiment vous déconnecter ?'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: const Text('Annuler'),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text('Déconnexion'),
                      ),
                    ],
                  ),
                ).then((ok) async {
                  if (ok == true && context.mounted) {
                    await auth.logout();
                    if (context.mounted) context.go('/home');
                  }
                });
              },
            ),
          ] else ...[
            const Divider(),
            ListTile(
              leading: const Icon(Icons.login),
              title: const Text('Connexion'),
              onTap: () {
                Navigator.pop(context);
                context.push('/login');
              },
            ),
            ListTile(
              leading: const Icon(Icons.person_add),
              title: const Text('Inscription'),
              onTap: () {
                Navigator.pop(context);
                context.push('/register');
              },
            ),
          ],
        ],
      ),
    );
  }
}
