# Coding Standards

Enforce code quality, consistency, and maintainability across the monorepo.

## Owner
Tech Lead Agent

## Priority
P0

## Acceptance Criteria
- [ ] CI fails on unused exports or dead code
- [ ] CI fails on lint errors
- [ ] Bundle size budgets enforced for web app
- [ ] Pre-commit hooks prevent bad commits
- [ ] PR template guides reviewers

## Completed
- [x] (empty initially)

## Current Work
- [ ] Configure ESLint with strict TypeScript rules
  - Set up @typescript-eslint/recommended-requiring-type-checking
  - Enable strict-boolean-expressions
  - Enforce explicit return types on exported functions
  - Require JSDoc comments on public APIs
  - Configure import sorting (eslint-plugin-import)
  - Set up consistent naming conventions
  - Add custom rules for domain patterns

- [ ] Set up "no unused code" gate
  - Install and configure ts-prune or knip
  - Create CI step to detect unused exports
  - Fail builds on unused code
  - Add exceptions file for intentionally unused code
  - Set up weekly report of potential dead code

- [ ] Configure bundle size budgets for web app
  - Install bundlesize or size-limit
  - Set initial baseline budgets
  - Configure per-package size limits
  - Add bundle analysis to CI
  - Fail PR builds if budgets exceeded
  - Generate bundle size reports

- [ ] Set up pre-commit hooks
  - Install husky for git hooks
  - Run lint-staged on pre-commit
  - Format code with Prettier
  - Run type checking on changed files
  - Validate commit message format
  - Run affected tests

- [ ] Create PR template with checklist
  - Add description section
  - Add testing checklist
  - Add security considerations
  - Add bundle size impact note
  - Add breaking changes section
  - Link to feature file
  - Add deployment notes

## Next Steps
- [ ] Set up code coverage requirements
- [ ] Configure Dependabot for dependency updates
- [ ] Create architecture decision records (ADRs) template
- [ ] Set up automated changelog generation
- [ ] Add performance benchmarking to CI
