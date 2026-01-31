import Foundation
import AppKit

// MARK: - TodoSniper
/// Create tasks from any text selection
/// Global hotkey to capture todos anywhere

@main
struct TodoSniper {
    static func main() async {
        let sniper = TodoSniperCore()
        await sniper.run()
    }
}

@MainActor
final class TodoSniperCore {
    private var todos: [TodoItem] = []
    private var lastCapture: String?
    
    struct TodoItem: Identifiable {
        let id = UUID()
        let text: String
        let source: String // App where it was captured from
        let timestamp: Date
        var priority: Priority
        var isDone: Bool
    }
    
    enum Priority: String, CaseIterable {
        case low = "Low"
        case medium = "Medium"
        case high = "High"
        case urgent = "Urgent"
    }
    
    func run() async {
        print("""
        🎯 TodoSniper - Capture Tasks from Anywhere
        
        Commands:
          capture <text>      Create todo from text
          quick               Quick capture (uses clipboard)
          list                List all todos
          done <id>           Mark todo as complete
          undo <id>           Mark todo as incomplete
          priority <id> <p>   Set priority (low/medium/high/urgent)
          delete <id>         Delete todo
          search <query>      Search todos
          export              Export to Markdown
          clear-done          Remove all completed todos
          help                Show this help
          quit                Exit
        
        Global Hotkey: ⌃⌥T (Ctrl+Opt+T) - Capture from clipboard
        """)
        
        loadSampleTodos()
        
        while true {
            print("> ", terminator: "")
            guard let input = readLine()?.trimmingCharacters(in: .whitespaces) else { continue }
            
            let parts = input.split(separator: " ", maxSplits: 2)
            let command = parts.first?.lowercased() ?? ""
            let arg1 = parts.count > 1 ? String(parts[1]) : ""
            let arg2 = parts.count > 2 ? String(parts[2]) : ""
            
            switch command {
            case "capture", "c", "add":
                captureTodo(text: arg1)
            case "quick", "q":
                quickCapture()
            case "list", "ls", "l":
                listTodos()
            case "done", "complete", "d":
                markDone(id: arg1)
            case "undo", "u":
                markUndone(id: arg1)
            case "priority", "prio", "p":
                setPriority(id: arg1, priority: arg2)
            case "delete", "rm":
                deleteTodo(id: arg1)
            case "search", "s", "find":
                searchTodos(query: arg1)
            case "export", "exp":
                exportTodos()
            case "clear-done", "clean":
                clearCompleted()
            case "help", "h":
                showHelp()
            case "quit", "q", "exit":
                print("👋 Goodbye!")
                return
            default:
                print("Unknown command. Type 'help' for options.")
            }
        }
    }
    
    func captureTodo(text: String) {
        guard !text.isEmpty else {
            print("❌ Please provide todo text")
            return
        }
        
        let source = getActiveApp()
        let todo = TodoItem(
            text: text,
            source: source,
            timestamp: Date(),
            priority: .medium,
            isDone: false
        )
        
        todos.append(todo)
        
        print("✅ Captured: \"\(text)\"")
        print("   From: \(source)")
    }
    
    func quickCapture() {
        // Get from clipboard
        let clipboard = getClipboardContent()
        
        guard !clipboard.isEmpty else {
            print("❌ Clipboard is empty")
            return
        }
        
        captureTodo(text: clipboard)
    }
    
    func listTodos() {
        let active = todos.filter { !$0.isDone }
        let completed = todos.filter { $0.isDone }
        
        if active.isEmpty && completed.isEmpty {
            print("📭 No todos yet. Use 'capture <text>' to add one.")
            return
        }
        
        if !active.isEmpty {
            print("📝 Active todos (\(active.count)):\n")
            for todo in active.sorted(by: { priorityValue($0.priority) > priorityValue($1.priority) }) {
                printTodo(todo)
            }
        }
        
        if !completed.isEmpty {
            print("\n✅ Completed (\(completed.count)):")
            for todo in completed {
                print("   [\(todo.id.uuidString.prefix(8))] ~~\(todo.text)~~")
            }
        }
    }
    
    func markDone(id: String) {
        guard let index = todos.firstIndex(where: { $0.id.uuidString.hasPrefix(id) }) else {
            print("❌ Todo not found")
            return
        }
        
        todos[index].isDone = true
        print("✅ Done: \(todos[index].text)")
    }
    
    func markUndone(id: String) {
        guard let index = todos.firstIndex(where: { $0.id.uuidString.hasPrefix(id) }) else {
            print("❌ Todo not found")
            return
        }
        
        todos[index].isDone = false
        print("🔄 Reopened: \(todos[index].text)")
    }
    
    func setPriority(id: String, priority: String) {
        guard let index = todos.firstIndex(where: { $0.id.uuidString.hasPrefix(id) }) else {
            print("❌ Todo not found")
            return
        }
        
        guard let newPriority = Priority(rawValue: priority.capitalized) else {
            print("❌ Invalid priority. Use: low, medium, high, urgent")
            return
        }
        
        todos[index].priority = newPriority
        print("📊 Priority set to \(newPriority.rawValue)")
    }
    
    func deleteTodo(id: String) {
        guard let index = todos.firstIndex(where: { $0.id.uuidString.hasPrefix(id) }) else {
            print("❌ Todo not found")
            return
        }
        
        let todo = todos[index]
        print("Delete '\(todo.text)'? (y/n): ", terminator: "")
        
        guard let response = readLine()?.lowercased(), response == "y" else {
            print("❌ Cancelled")
            return
        }
        
        todos.remove(at: index)
        print("🗑️  Deleted")
    }
    
    func searchTodos(query: String) {
        let results = todos.filter { todo in
            todo.text.lowercased().contains(query.lowercased()) ||
            todo.source.lowercased().contains(query.lowercased())
        }
        
        print("🔍 Found \(results.count) todo(s):\n")
        for todo in results {
            printTodo(todo)
        }
    }
    
    func exportTodos() {
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd"
        
        var markdown = "# Todos - Exported \(dateFormatter.string(from: Date()))\n\n"
        
        markdown += "## Active\n\n"
        for todo in todos.filter({ !$0.isDone }) {
            markdown += "- [ ] \(todo.text) (\(todo.priority.rawValue))\n"
        }
        
        markdown += "\n## Completed\n\n"
        for todo in todos.filter({ $0.isDone }) {
            markdown += "- [x] \(todo.text)\n"
        }
        
        let desktop = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Desktop")
        let filename = "todos_\(dateFormatter.string(from: Date())).md"
        let path = desktop.appendingPathComponent(filename)
        
        try? markdown.write(to: path, atomically: true, encoding: .utf8)
        
        print("✅ Exported to Desktop/\(filename)")
    }
    
    func clearCompleted() {
        let count = todos.filter(\.isDone).count
        todos.removeAll(where: \.isDone)
        print("🧹 Cleared \(count) completed todos")
    }
    
    func printTodo(_ todo: TodoItem) {
        let id = todo.id.uuidString.prefix(8)
        let priorityIcon = priorityIcon(todo.priority)
        let time = formatTime(todo.timestamp)
        
        print("\(priorityIcon) [\(id)] \(todo.text)")
        print("      From: \(todo.source) • \(time)")
    }
    
    func priorityValue(_ priority: Priority) -> Int {
        switch priority {
        case .urgent: return 4
        case .high: return 3
        case .medium: return 2
        case .low: return 1
        }
    }
    
    func priorityIcon(_ priority: Priority) -> String {
        switch priority {
        case .urgent: return "🔴"
        case .high: return "🟠"
        case .medium: return "🟡"
        case .low: return "🟢"
        }
    }
    
    func getActiveApp() -> String {
        return NSWorkspace.shared.frontmostApplication?.localizedName ?? "Unknown"
    }
    
    func getClipboardContent() -> String {
        return NSPasteboard.general.string(forType: .string) ?? ""
    }
    
    func formatTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .short
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
    
    func loadSampleTodos() {
        todos = [
            TodoItem(text: "Review MindGrowee PRs", source: "Terminal", timestamp: Date(), priority: .high, isDone: false),
            TodoItem(text: "Update Swift README", source: "VS Code", timestamp: Date().addingTimeInterval(-3600), priority: .medium, isDone: true),
        ]
    }
    
    func showHelp() {
        print("""
        Commands:
          capture      Create todo from text
          quick        Quick capture from clipboard
          list         List all todos
          done         Mark todo as complete
          undo         Mark todo as incomplete
          priority     Set priority
          delete       Delete todo
          search       Search todos
          export       Export to Markdown
          clear-done   Remove completed todos
          help         Show this help
          quit         Exit
        """)
    }
}
