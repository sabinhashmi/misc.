# Navigation Architecture Documentation

## Overview

This document describes the robust navigation architecture implemented for the Avira Aviation Flutter app. The architecture follows modern Flutter best practices using GoRouter with a shell-based approach for consistent navigation experience.

## Architecture Components

### 1. AppShell (`app_shell.dart`)
The `AppShell` provides the persistent navigation structure for the main app:
- **Persistent App Bar**: Uses the existing `CustomAppBar` component
- **Persistent Bottom Navigation**: Three tabs (Home, Suppliers, Settings)
- **Dynamic Content Area**: Changes based on current route
- **Tab State Management**: Uses Riverpod for state synchronization

### 2. Router Configuration (`app_router.dart`)
The router uses a hierarchical structure with `ShellRoute` for nested navigation:

```
/ (Splash - No shell)
├── /onboarding (No shell)
├── /login (No shell)
├── /signup (No shell)
└── /app (Shell starts here)
    ├── /app/home (Tab 0)
    │   └── /app/home/recent-bookings
    ├── /app/suppliers (Tab 1)
    │   ├── /app/suppliers/favorites
    │   └── /app/suppliers/profile
    └── /app/settings (Tab 2)
        ├── /app/settings/profile
        │   ├── /app/settings/profile/edit
        │   └── /app/settings/profile/delete-account
        ├── /app/settings/privacy
        ├── /app/settings/about
        └── /app/settings/faq
```

## Key Features

### 1. Persistent Navigation
- App bar and bottom navigation remain visible throughout main app flow
- Only content area changes when navigating between screens
- Consistent user experience across all main screens

### 2. Automatic Back Button Handling
- GoRouter automatically provides back button functionality
- No need for manual `.pop()` calls or hacky navigation shortcuts
- Proper route stack management ensures stable navigation

### 3. Tab State Preservation
- Each tab maintains its own navigation stack
- Tab selection automatically updates based on current route
- Seamless switching between tabs without losing context

### 4. Error Handling
- Global error page for invalid routes
- Automatic redirect to home for unhandled navigation
- Graceful fallback mechanisms

## Usage Patterns

### Navigation Between Tabs
```dart
// Navigate to different tabs
context.go('/app/home');      // Home tab
context.go('/app/suppliers'); // Suppliers tab
context.go('/app/settings');  // Settings tab
```

### Nested Navigation
```dart
// Navigate to nested screens within tabs
context.go('/app/home/recent-bookings');
context.go('/app/suppliers/favorites');
context.go('/app/settings/profile/edit');
```

### Passing Data
```dart
// Pass data using extra parameter
context.go('/app/suppliers/profile', extra: supplierObject);
```

## Screen Structure

### Shell-Based Screens
Screens within the shell should NOT include:
- Individual `Scaffold` wrappers
- Custom app bars
- Bottom navigation bars

Example:
```dart
class HomeScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      // Screen content only
      child: Column(children: [...]),
    );
  }
}
```

### Non-Shell Screens
Authentication and onboarding screens can use full `Scaffold`:
```dart
class LoginScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(...),
      body: ...,
    );
  }
}
```

## Benefits

### 1. Consistency
- Uniform navigation experience across all screens
- Persistent UI elements reduce cognitive load
- Professional app-like behavior

### 2. Maintainability
- Centralized navigation logic
- Easy to add new routes and screens
- Clear separation of concerns

### 3. Scalability
- Hierarchical route structure supports complex navigation flows
- Easy to extend with new tabs or nested screens
- Modular architecture allows independent development

### 4. Robustness
- Automatic error handling and fallbacks
- No broken navigation states
- Proper route stack management

## Implementation Details

### Provider Integration
The navigation system integrates with Riverpod for state management:
- `currentTabIndexProvider` tracks active tab
- Automatic tab synchronization with route changes
- Clean state management patterns

### Route Matching
Routes are matched hierarchically:
1. Authentication routes (no shell)
2. Main app routes (with shell)
3. Nested routes within tabs
4. Error fallback for unmatched routes

### Performance Considerations
- Lazy loading of route content
- Efficient state updates to prevent unnecessary rebuilds
- Optimized tab switching with preserved state

## Future Extensions

### Adding New Tabs
1. Add new tab to `BottomNavigationBar` in `AppShell`
2. Update `_onTabTapped` method with new route
3. Add new route group in `app_router.dart`
4. Update `updateTabIndexForRoute` function

### Adding Nested Routes
1. Add new `GoRoute` as child of existing route
2. Update navigation calls in relevant screens
3. Ensure screen follows shell-based structure

### Authentication Integration
The redirect logic in the router can be extended to:
- Check authentication status
- Redirect unauthenticated users to login
- Handle role-based access control

## Troubleshooting

### Common Issues
1. **Screen has app bar when it shouldn't**: Remove `Scaffold` wrapper from shell-based screens
2. **Navigation not working**: Check route paths match exactly
3. **Tab not updating**: Verify route starts with correct prefix (`/app/home`, `/app/suppliers`, etc.)
4. **Back button not appearing**: Ensure proper route hierarchy and nesting

### Debug Tips
- Use Flutter Inspector to check route stack
- Enable GoRouter logging for debugging
- Check console for navigation errors
- Verify route paths in browser URL (web) or debug console

This architecture provides a solid foundation for navigation that is both user-friendly and developer-friendly, ensuring consistent behavior and easy maintenance as the app grows.
