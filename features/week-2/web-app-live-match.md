# Web App Live Match View

Mobile-first live match viewing experience with real-time updates and comprehensive match state display.

## Owner
Frontend Agent

## Priority
P0

## Acceptance Criteria
- [ ] Works correctly on mobile viewport (375px width)
- [ ] Updates in real-time via SSE subscription
- [ ] Match list page displays all active matches
- [ ] Live match view shows complete match state
- [ ] Score updates without page refresh
- [ ] Commentary feed placeholder visible
- [ ] Responsive design adapts to tablet/desktop

## Completed
- [x] (empty initially)

## Current Work
- [ ] Match list page
  - Fetch matches from provider API or Firestore
  - Display match cards with: teams, score, status
  - Filter by status (LIVE, UPCOMING, COMPLETED)
  - Click match card navigates to live view
  - Auto-refresh every 30 seconds

- [ ] Live match view component
  - Score display
    - Team names and scores
    - Overs completed
    - Current run rate
    - Required run rate (if chasing)

  - Current batsmen section
    - Batsman names
    - Individual runs and balls faced
    - Strike rate
    - Indicate striker with visual marker

  - Current bowler section
    - Bowler name
    - Overs bowled
    - Runs conceded
    - Wickets taken
    - Economy rate

  - Last 6 balls visualization
    - Visual representation (0, 1, 2, 4, 6, W)
    - Color-coded (boundaries, wickets)
    - Horizontal scrollable row

  - Commentary feed placeholder
    - Header with "Commentary" title
    - Empty state message
    - Reserved space for Week 3 implementation

- [ ] Mobile-first responsive design
  - Optimize for 375px viewport first
  - Stack elements vertically on mobile
  - Use appropriate font sizes (16px min)
  - Touch-friendly tap targets (44px min)
  - Test on iOS Safari and Chrome Android

- [ ] SSE subscription hook
  - Custom React hook useMatchStream(matchId)
  - Establish SSE connection on mount
  - Update local state on events received
  - Clean up connection on unmount
  - Handle reconnection on network failure

## Next Steps
- [ ] Add loading states and skeletons
- [ ] Implement error boundaries
- [ ] Add offline indicator
- [ ] Create desktop optimized layout
- [ ] Add match highlights section
