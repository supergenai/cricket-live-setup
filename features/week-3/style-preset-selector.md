# Commentary Style Preset Selector

Provides users with 4 distinct commentary style presets that alter the tone and personality of AI-generated commentary.

## Owner
Frontend Agent

## Priority
P0

## Acceptance Criteria
- [ ] Commentary tone visibly changes based on selected preset
- [ ] Preference persists across sessions for both anonymous and logged-in users
- [ ] UI clearly displays available presets with examples
- [ ] Default preset auto-selected on first visit
- [ ] Style changes apply in real-time without page reload

## Completed
- [x] (empty initially)

## Current Work
- [ ] Design style preset UI component
  - Create 4 presets:
    - "Professional" (neutral, factual, formal)
    - "Enthusiastic" (energetic, exclamatory, fan-like)
    - "Analytical" (stats-heavy, tactical insights)
    - "Humorous" (light-hearted, witty, meme-friendly)
  - Display preset cards with icons and sample commentary
  - Highlight currently selected preset
  - Radio button or toggle selection UI
  - Position in settings panel or sidebar

- [ ] Implement local storage for anonymous users
  - Save selected preset to localStorage on change
  - Key: "cricketapp_commentary_style"
  - Load from localStorage on app init
  - Default to "Professional" if not set
  - Handle localStorage quota exceeded gracefully

- [ ] Integrate Firestore user preferences for logged-in users
  - Save preset to Firestore users/{uid}/preferences/commentary_style
  - Read from Firestore on login
  - Override localStorage with Firestore value after login
  - Update Firestore on preset change (debounced)
  - Handle offline mode with local cache

- [ ] Adapt commentary display to selected style
  - Pass selected style to AI prompt templates as parameter
  - Modify prompt instructions based on style (e.g., "Be humorous and witty")
  - Display style badge next to commentary lines (optional)
  - Ensure style consistency across live lines, summaries, memes

- [ ] Set default preset selection
  - Default to "Professional" on first visit
  - Show onboarding tooltip explaining presets (first visit only)
  - Allow users to reset to default in settings

## Next Steps
- [ ] Add custom style creator (user-defined prompts)
- [ ] A/B test which preset drives most engagement
- [ ] Show popular presets based on community usage
- [ ] Add style preview mode (apply temporarily without saving)
