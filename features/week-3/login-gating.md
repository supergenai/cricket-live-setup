# Login Gating and Session Tracking

Implements soft authentication gating for premium features while allowing anonymous browsing with Firebase Auth integration.

## Owner
Frontend Agent

## Priority
P1

## Acceptance Criteria
- [ ] Gating works without breaking core browsing experience
- [ ] Smooth login/signup flow with minimal friction
- [ ] Anonymous session limits enforced (5-10 sessions)
- [ ] Chat feature gated behind login
- [ ] Preference saving gated for anonymous users after limit
- [ ] Soft gate banner appears at appropriate times

## Completed
- [x] (empty initially)

## Current Work
- [ ] Integrate Firebase Auth
  - Set up Firebase SDK in frontend
  - Configure Google OAuth provider
  - Add email/password authentication (optional)
  - Handle auth state changes (login, logout, session expire)
  - Store auth token in secure cookie or localStorage

- [ ] Implement anonymous session tracking
  - Track anonymous sessions with unique ID (UUID in localStorage)
  - Increment session counter on each visit (different browser sessions)
  - Allow 5-10 sessions before requiring login
  - Display session count in subtle UI ("3 sessions remaining")
  - Reset counter only on login, not on logout

- [ ] Gate chat feature behind login
  - Hide chat input when user is not logged in
  - Show "Login to chat" placeholder message
  - Display login button in chat panel
  - Redirect to chat after successful login
  - Preserve chat context if user logs in mid-session

- [ ] Gate preference saving behind login after limit
  - Allow anonymous users to change presets but don't persist after 5 sessions
  - Show banner: "Login to save your preferences permanently"
  - Temporary preferences work in current session
  - Sync preferences to Firestore immediately after login

- [ ] Implement soft gate banner
  - Non-intrusive banner at top or bottom of screen
  - Triggers:
    - After 3 anonymous sessions: "Login to unlock chat and save preferences"
    - After 5 sessions: "You've reached the session limit. Login to continue customizing."
  - Dismissible (but reappears next session)
  - CTA button: "Login with Google" or "Sign Up"
  - Don't block core match viewing

- [ ] Build login/signup flow UI
  - Modal or dedicated page for login
  - Google OAuth button (primary)
  - Email/password form (optional fallback)
  - "Continue as Guest" option
  - Terms of service and privacy policy links
  - Error handling (wrong credentials, network failure)
  - Success state: close modal, show welcome toast

## Next Steps
- [ ] Add social login providers (Twitter, Facebook)
- [ ] Implement password reset flow
- [ ] Build user profile page with settings
- [ ] Add logout functionality with confirmation
- [ ] Track login conversion rate from soft gate
