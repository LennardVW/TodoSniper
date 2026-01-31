import Foundation
import AppKit

// MARK: - TodoSniper
/// REAL Todo capture with JSON persistence and priority

@main
struct TodoSniper {
    static func main() async {
        let sniper = TodoSniperCore()
        await sniper.run()
    }
}

@MainActor
final class TodoSniperCore {
    private var todos: [Todo] = []
    private let dataPath = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent(".todosniper/todos.json")
    
    struct Todo: Codable, Identifiable {
        let id: UUID
        var text: String
        var priority: Priority
        var isDone: Bool
        var created: Date
        var dueDate: Date?
        var tags: [String]
        var source: String
    }
    
    enum Priority: String, Codable, CaseIterable {
        case low = "low"
        case medium = "medium"
        case high = "high"
        case urgent = "urgent"
    }
    
    func run() async {
        loadTodos()
        
        print("""
        🎯 TodoSniper - Task Capture
        
        Commands:
          add <text> [@tag] [!priority] [+date]
          capture           Capture from clipboard
          list              Show all todos
          today             Show today's todos
          done <id>         Mark as done
        
        Examples:
          add Buy milk @shopping !high +tomorrow
          add Call mom @personal +friday
        
        Priorities: !low, !medium, !high, !urgent
        Dates: +today, +tomorrow, +friday, +3days
        """)
        
        while true {
            print("> ", terminator: "")
            guard let input = readLine()?.trimmingCharacters(in: .whitespaces) else { continue }
            
            let parts = input.split(separator: " ", maxSplits: 1)
            let command = parts.first?.lowercased() ?? ""
            let arg = parts.count > 1 ? String(parts[1]) : ""
            
            switch command {
            case "add", "a":
                addTodo(arg)
            case "capture", "c":
                captureFromClipboard()
            case "list", "ls", "l":
                listTodos()
            case "today", "t":
                listToday()
            case "done", "d":
                markDone(id: arg)
            case "undo", "u":
                markUndone(id: arg)
            case "delete", "rm":
                deleteTodo(id: arg)
            case "clear":
                clearCompleted()
            case "export":
                exportTodos()
            case "quit", "q":
                print("👋 Goodbye!")
                return
            default:
                if !input.isEmpty {
                    addTodo(input)
                }
            }
        }
    }
    
    func addTodo(_ input: String) {
        guard !input.isEmpty else { return }
        
        var text = input
        var priority: Priority = .medium
        var tags: [String] = []
        var dueDate: Date?
        
        // Parse priority
        if text.contains("!urgent") {
            priority = .urgent
            text = text.replacingOccurrences(of: "!urgent", with: "")
        } else if text.contains("!high") {
            priority = .high
            text = text.replacingOccurrences(of: "!high", with: "")
        } else if text.contains("!low") {
            priority = .low
            text = text.replacingOccurrences(of: "!low", with: "")
        } else if text.contains("!medium") {
            text = text.replacingOccurrences(of: "!medium", with: "")
        }
        
        // Parse tags
        let tagPattern = /@(\w+)/
        if let regex = try? NSRegularExpression(pattern: tagPattern) {
            let matches = regex.matches(in: text, range: NSRange(text.startIndex..., in: text))
            for match in matches {
                if let range = Range(match.range(at: 1), in: text) {
                    tags.append(String(text[range]))
                }
            }
            text = regex.stringByReplacingMatches(in: text, range: NSRange(text.startIndex..., in: text), withTemplate: "")
        }
        
        // Parse dates
        if text.contains("+today") {
            dueDate = Date()
            text = text.replacingOccurrences(of: "+today", with: "")
        } else if text.contains("+tomorrow") {
            dueDate = Calendar.current.date(byAdding: .day, value: 1, to: Date())
            text = text.replacingOccurrences(of: "+tomorrow", with: "")
        }
        
        text = text.trimmingCharacters(in: .whitespaces)
        
        let todo = Todo(
            id: UUID(),
            text: text,
            priority: priority,
            isDone: false,
            created: Date(),
            dueDate: dueDate,
            tags: tags,
            source: getActiveApp()
        )
        
        todos.insert(todo, at: 0)
        saveTodos()
        
        print("✅ Added: \"\(text)\" \(priorityIcon(priority))")
        if !tags.isEmpty { print("   Tags: \(tags.joined(separator: ", "))") }
    }
    
    func captureFromClipboard() {
        let pasteboard = NSPasteboard.general
        guard let text = pasteboard.string(forType: .string), !text.isEmpty else {
            print("❌ Clipboard is empty")
            return
        }
        
        addTodo(text)
        print("   📋 Captured from clipboard")
    }
    
    func listTodos() {
        let active = todos.filter { !$0.isDone }
        
        guard !active.isEmpty else {
            print("📭 No active todos")
            return
        }
        
        print("📝 Active todos (\(active.count)):\n")
        for todo in active.sorted(by: { priorityValue($0.priority) > priorityValue($1.priority) }) {
            printTodo(todo)
        }
        
        let done = todos.filter { $0.isDone }
        if !done.isEmpty {
            print("\n✅ Completed: \(done.count)")
        }
    }
    
    func listToday() {
        let today = Calendar.current.startOfDay(for: Date())
        let todayTodos = todos.filter { todo in
            guard !todo.isDone else { return false }
            if let due = todo.dueDate {
                return Calendar.current.isDate(due, inSameDayAs: today)
            }
            return Calendar.current.isDate(todo.created, inSameDayAs: today)
        }
        
        if todayTodos.isEmpty {
            print("📭 Nothing for today")
        } else {
            print("📅 Today (\(todayTodos.count)):\n")
            for todo in todayTodos {
                printTodo(todo)
            }
        }
    }
    
    func markDone(id: String) {
        guard let index = todos.firstIndex(where: { $0.id.uuidString.hasPrefix(id) }) else {
            print("❌ Todo not found")
            return
        }
        todos[index].isDone = true
        saveTodos()
        print("✅ Done: \(todos[index].text)")
    }
    
    func markUndone(id: String) {
        guard let index = todos.firstIndex(where: { $0.id.uuidString.hasPrefix(id) }) else {
            print("❌ Todo not found")
            return
        }
        todos[index].isDone = false
        saveTodos()
        print("🔄 Reopened: \(todos[index].text)")
    }
    
    func deleteTodo(id: String) {
        guard let index = todos.firstIndex(where: { $0.id.uuidString.hasPrefix(id) }) else {
            print("❌ Todo not found")
            return
        }
        todos.remove(at: index)
        saveTodos()
        print("🗑️  Deleted")
    }
    
    func clearCompleted() {
        let count = todos.filter(\.isDone).count
        todos.removeAll(where: \.isDone)
        saveTodos()
        print("🧹 Cleared \(count) completed todos")
    }
    
    func exportTodos() {
        var markdown = "# Todos\n\n## Active\n\n"
        for todo in todos.filter({ !$0.isDone }) {
            markdown += "- [ ] \(todo.text)\n"
        }
        markdown += "\n## Completed\n\n"
        for todo in todos.filter({ $0.isDone }) {
            markdown += "- [x] \(todo.text)\n"
        }
        
        let desktop = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Desktop/todos.md")
        try? markdown.write(to: desktop, atomically: true, encoding: .utf8)
        print("✅ Exported to Desktop/todos.md")
    }
    
    func printTodo(_ todo: Todo) {
        let id = todo.id.uuidString.prefix(6)
        let tagStr = todo.tags.isEmpty ? "" : " [\(todo.tags.joined(separator: ", "))]"
        print("\(priorityIcon(todo.priority)) [\(id)] \(todo.text)\(tagStr)")
    }
    
    func priorityIcon(_ p: Priority) -> String {
        switch p {
        case .urgent: return "🔴"
        case .high: return "🟠"
        case .medium: return "🟡"
        case .low: return "🟢"
        }
    }
    
    func priorityValue(_ p: Priority) -> Int {
        switch p {
        case .urgent: return 4
        case .high: return 3
        case .medium: return 2
        case .low: return 1
        }
    }
    
    func getActiveApp() -> String {
        NSWorkspace.shared.frontmostApplication?.localizedName ?? "Unknown"
    }
    
    func loadTodos() {
        guard let data = try? Data(contentsOf: dataPath),
              let saved = try? JSONDecoder().decode([Todo].self, from: data) else {
            return
        }
        todos = saved
    }
    
    func saveTodos() {
        try? FileManager.default.createDirectory(at: dataPath.deletingLastPathComponent(), withIntermediateDirectories: true)
        guard let data = try? JSONEncoder().encode(todos) else { return }
        try? data.write(to: dataPath)
    }
}

import AppKit
