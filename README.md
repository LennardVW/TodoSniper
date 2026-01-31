# TodoSniper

🎯 Create tasks from any text selection. Capture todos instantly from anywhere.

## Features

- ⚡ **Instant Capture** - Global hotkey from any app
- 📋 **Clipboard Magic** - Convert selection to task
- 🔗 **Source Tracking** - Knows where task came from
- 📅 **Smart Dates** - "tomorrow", "next week" parsing
- 🏷️ **Auto Tags** - Categorizes automatically
- 🔔 **Reminders** - Native macOS notifications
- 📊 **Priority Inbox** - Eisenhower matrix support
- 🔄 **Sync** - Reminders, Things, Todoist support

## Installation

```bash
git clone https://github.com/LennardVW/TodoSniper.git
cd TodoSniper
swift build -c release
cp .build/release/todosniper /usr/local/bin/
```

## Usage

### Global Hotkey
Default: `Ctrl + Option + T`

1. Select text anywhere
2. Press hotkey
3. Task captured instantly

### CLI Commands

```bash
# Quick capture from clipboard
todosniper quick

# Add with priority
todosniper add "Fix bug in login" --priority high

# Natural language dates
todosniper add "Call mom tomorrow"
todosniper add "Submit report next friday"

# List tasks
todosniper list
todosniper list --today

# Complete task
todosniper done <id>
```

## Smart Parsing

| Input | Parsed Result |
|-------|---------------|
| "Buy milk tomorrow" | Task: Buy milk, Due: Tomorrow |
| "URGENT: Fix crash" | Task: Fix crash, Priority: High |
| "Review PR #123" | Task: Review PR, Tag: github |
| "email john@acme.com" | Task: Email John, Tag: email |

## Integrations

### Apple Reminders
```bash
todosniper sync reminders
```

### Things 3
```bash
todosniper sync things
```

### Todoist
```bash
todosniper config todoist-token YOUR_TOKEN
todosniper sync todoist
```

### MindGrowee
```bash
todosniper sync mindgrowee
# Syncs with your habit tracker
```

## Export Formats

```bash
# Markdown
todosniper export --format md

# JSON
todosniper export --format json

# CSV
todosniper export --format csv
```

## Configuration

`~/.todosniper/config.json`:
```json
{
  "hotkey": "ctrl+opt+t",
  "defaultPriority": "medium",
  "autoTag": true,
  "notifications": true,
  "integrations": ["reminders"]
}
```

## Requirements
- macOS 15.0+ (Tahore)
- Swift 6.0+
- Accessibility permissions (for text selection)

## License
MIT
