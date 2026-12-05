# Elixir Conventions

## Code Style

- Use `mix format` with Quokka plugin for consistent formatting
- Follow Elixir naming conventions: `snake_case` for functions/variables,
  `PascalCase` for modules
- Use `@moduledoc` and `@doc` for all public modules and functions
- Prefer pattern matching over conditional logic where appropriate
- Use `with` statements for complex error handling chains

## Module Organization

- Main module: `TableauSocialExtension` (entry point)
- Core modules under `TableauSocialExtension.*`:
  - `Config` - configuration handling
  - `Platform` - platform-specific handlers
  - `SocialBlock` - `<dl social-block>` processing
  - `SocialLink` - `<a social-{platform}>` processing
  - `Html` - HTML manipulation utilities
  - `ErrorDisplay` - development error rendering

## Testing Standards

- All public functions require ExUnit tests
- Test files mirror lib structure: `test/{module}_test.exs`
- Use descriptive test names with `describe` blocks
- Platform-specific tests go in `test/platform/`
- Support modules in `test/support/`

## Dependencies

- Runtime: Floki (HTML parsing), Tableau (static site generator)
- Dev/Test: Credo (linting), Dialyxir (type checking), ExCoveralls (coverage),
  ExDoc (docs), Quokka (formatting)
- New dependencies require discussion and justification

## Error Handling

- Development mode: Visual error display in browser
- Production mode: Silent failure with logging
- Use structured error types, not generic exceptions
- Provide helpful error messages with context
