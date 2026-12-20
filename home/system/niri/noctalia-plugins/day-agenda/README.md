# Day Agenda

A full-height side panel showing today's calendar events on an hourly
timeline, with a red marker for the current time.

- Reads the calendars Noctalia already syncs (Google / CalDAV) through
  `noctalia.calendarEvents()`. Connect the account in Noctalia's calendar
  settings first.
- One pixel per minute. Overlapping events sit side by side.
- The current event gets a red border. The timeline scrolls to the current time.
- Toggled with `noctalia msg panel-toggle monkeman/day-agenda:agenda` (bound to `super+a` in niri).
