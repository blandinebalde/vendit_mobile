import 'package:go_router/go_router.dart';

import '../providers/auth_provider.dart';
import '../screens/admin_pending_screen.dart';
import '../screens/annonce_detail_screen.dart';
import '../screens/buy_credits_screen.dart';
import '../screens/cart_screen.dart';
import '../screens/catalogue_screen.dart';
import '../screens/create_annonce_screen.dart';
import '../screens/dashboard_screen.dart';
import '../screens/home_screen.dart';
import '../screens/login_screen.dart';
import '../screens/my_annonces_screen.dart';
import '../screens/profile_edit_screen.dart';
import '../screens/register_screen.dart';
import '../screens/splash_screen.dart';

class AppRouter {
  static GoRouter createRouter(AuthProvider authProvider) {
    return GoRouter(
      initialLocation: '/',
      refreshListenable: authProvider,
      redirect: (context, state) {
        final loading = authProvider.loading;
        final isAuth = authProvider.isAuthenticated;
        final user = authProvider.user;
        final path = state.uri.path;

        if (loading) return null;
        if (path == '/' || path == '/splash') return null;

        if (path == '/login' || path == '/register') {
          return isAuth ? _homeOrAdmin(user) : null;
        }

        if (!isAuth) {
          if (path.startsWith('/admin')) return '/login';
          if (path == '/my-annonces') return '/login';
          if (path == '/dashboard') return '/login';
          if (path == '/cart') return '/login';
          if (path == '/vendre') return '/login';
          if (path == '/credits') return '/login';
          if (path == '/profile') return '/login';
          return null;
        }

        if (path.startsWith('/admin') && user != null && !user.isAdmin) {
          return '/home';
        }
        return null;
      },
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => const SplashScreen(),
        ),
        GoRoute(
          path: '/splash',
          builder: (context, state) => const SplashScreen(),
        ),
        GoRoute(
          path: '/login',
          builder: (context, state) => const LoginScreen(),
        ),
        GoRoute(
          path: '/register',
          builder: (context, state) => const RegisterScreen(),
        ),
        GoRoute(
          path: '/home',
          builder: (context, state) => const HomeScreen(),
        ),
        GoRoute(
          path: '/catalogue',
          builder: (context, state) {
            final search = state.uri.queryParameters['search'];
            final categoryId = state.uri.queryParameters['categoryId'];
            return CatalogueScreen(
              search: search,
              categoryId: categoryId != null ? int.tryParse(categoryId) : null,
            );
          },
        ),
        GoRoute(
          path: '/annonce/:id',
          builder: (context, state) {
            final id = state.pathParameters['id']!;
            return AnnonceDetailScreen(annonceId: int.tryParse(id) ?? 0);
          },
        ),
        GoRoute(
          path: '/dashboard',
          builder: (context, state) => const DashboardScreen(),
        ),
        GoRoute(
          path: '/cart',
          builder: (context, state) => const CartScreen(),
        ),
        GoRoute(
          path: '/vendre',
          builder: (context, state) => const CreateAnnonceScreen(),
        ),
        GoRoute(
          path: '/credits',
          builder: (context, state) => const BuyCreditsScreen(),
        ),
        GoRoute(
          path: '/profile',
          builder: (context, state) => const ProfileEditScreen(),
        ),
        GoRoute(
          path: '/my-annonces',
          builder: (context, state) => const MyAnnoncesScreen(),
        ),
        GoRoute(
          path: '/admin',
          builder: (context, state) => const AdminPendingScreen(),
        ),
      ],
    );
  }

  static String _homeOrAdmin(dynamic user) {
    if (user?.isAdmin == true) return '/admin';
    return '/home';
  }
}
