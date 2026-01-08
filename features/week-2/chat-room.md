# Chat Room

Real-time match chat with spam detection, rate limiting, and stable multi-user support.

## Owner
Realtime Agent

## Priority
P0

## Acceptance Criteria
- [ ] 50 concurrent users maintain stable chat
- [ ] Rate limits prevent message spam
- [ ] Repeated messages blocked
- [ ] URLs blocked from messages
- [ ] Messages appear in real-time for all users
- [ ] Chat history persists in Firestore
- [ ] User can see their own messages immediately

## Completed
- [x] (empty initially)

## Current Work
- [ ] Firestore chat collection per match
  - Collection path: /matches/{matchId}/chat
  - Document fields:
    - userId (or "anon_{uuid}" for anonymous)
    - username (display name)
    - message (text content)
    - timestamp (server timestamp)
    - flagged (boolean for spam/moderation)
  - Index on timestamp for ordered retrieval

- [ ] Real-time message subscription
  - Subscribe to last 100 messages
  - Order by timestamp descending
  - Auto-scroll to latest message
  - Optimistic UI update for own messages
  - Handle new message additions
  - Clean up listener on unmount

- [ ] Rate limiting per user
  - Limit: 5 messages per minute per user
  - Track message timestamps in memory
  - Return error if limit exceeded
  - Display rate limit warning to user
  - Reset counter after 1 minute

- [ ] Basic spam detection
  - Repeated messages detection
    - Compare with last 3 messages from same user
    - Block if exact match found
    - Show "duplicate message" error

  - URL blocking
    - Regex check for http://, https://, www.
    - Reject messages containing URLs
    - Show "URLs not allowed" error

  - Auto-flag suspicious messages
    - Set flagged=true in Firestore
    - Hide from other users (filter client-side)
    - Admin review queue (future work)

- [ ] Chat UI component
  - Message list with virtualization
  - Input field with send button
  - Character limit indicator (200 chars max)
  - Disabled state when rate limited
  - User avatar placeholders
  - Timestamp display (relative time)
  - Auto-focus input after send

## Next Steps
- [ ] Add user mentions (@username)
- [ ] Implement emoji picker
- [ ] Add message reactions
- [ ] Create admin moderation panel
- [ ] Add profanity filter
- [ ] Implement user blocking
