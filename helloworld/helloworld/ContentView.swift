//
//  ContentView.swift
//  helloworld
//
//  Created by Shanmuganathan Gurusamy on 30/10/25.
//

import SwiftUI

struct ContentView: View {
    struct TodoItem: Identifiable {
        let id = UUID()
        var title: String
        var isCompleted: Bool
        var date: Date
    }

    @State private var todos: [TodoItem] = []
    @State private var newTodoTitle: String = ""
    @State private var newTodoDate: Date = Date()

    private enum ViewMode: String, CaseIterable, Identifiable {
        case selected
        case all
        var id: String { rawValue }
        var title: String { self == .selected ? "Selected" : "All" }
    }
    @State private var viewMode: ViewMode = .selected
    @State private var selectedDate: Date = Date()

    var body: some View {
        NavigationView {
            ZStack {
                // Background gradient
                LinearGradient(
                    colors: [
                        Color.pink.opacity(0.45),
                        Color.purple.opacity(0.55),
                        Color.blue.opacity(0.55)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()

                VStack(spacing: 16) {
                    // View mode + date picker
                    HStack(spacing: 12) {
                        Picker("Mode", selection: $viewMode) {
                            ForEach(ViewMode.allCases) { mode in
                                Text(mode.title).tag(mode)
                            }
                        }
                        .pickerStyle(.segmented)

                        if viewMode == .selected {
                            DatePicker("Date", selection: $selectedDate, displayedComponents: .date)
                                .labelsHidden()
                                .tint(.white)
                        }
                    }
                    .padding(.horizontal)

                    // Add bar
                    HStack(spacing: 10) {
                        Image(systemName: "square.and.pencil")
                            .foregroundStyle(.white.opacity(0.9))
                        TextField("Add a task…", text: $newTodoTitle)
                            .textFieldStyle(.plain)
                            .foregroundStyle(.white)
                            .submitLabel(.done)
                            .onSubmit(addTodo)
                        DatePicker("Date", selection: $newTodoDate, displayedComponents: .date)
                            .labelsHidden()
                            .tint(.white)
                        Button(action: addTodo) {
                            Image(systemName: "plus.circle.fill")
                                .symbolRenderingMode(.hierarchical)
                                .font(.system(size: 22, weight: .semibold))
                        }
                        .foregroundStyle(.white)
                        .disabled(newTodoTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(Color.white.opacity(0.16))
                            .shadow(color: .black.opacity(0.15), radius: 10, x: 0, y: 6)
                    )
                    .padding(.horizontal)

                    // List
                    Group {
                        if displayedIndices.isEmpty {
                            VStack(spacing: 12) {
                                Image(systemName: "leaf.fill")
                                    .font(.system(size: 48))
                                    .foregroundStyle(.white.opacity(0.9))
                                Text("No tasks")
                                    .font(.headline)
                                    .foregroundStyle(.white.opacity(0.95))
                                Text("Add a task to get started.")
                                    .font(.subheadline)
                                    .foregroundStyle(.white.opacity(0.8))
                            }
                            .padding(.top, 40)
                        } else {
                            if viewMode == .all {
                                List {
                                    ForEach(groupedDisplayedIndices, id: \.0) { day, indices in
                                        Section(
                                            header: Text(Self.dateFormatter.string(from: day))
                                                .foregroundStyle(.white.opacity(0.9))
                                        ) {
                                            ForEach(indices, id: \.self) { idx in
                                                TodoRow(todo: $todos[idx])
                                                    .listRowSeparator(.hidden)
                                                    .listRowBackground(Color.clear)
                                            }
                                            .onDelete { offsets in
                                                deleteByOffsets(offsets, within: indices)
                                            }
                                        }
                                    }
                                }
                                .listStyle(.insetGrouped)
                                .modifier(HideListBackground())
                            } else {
                                List {
                                    ForEach(displayedIndices, id: \.self) { idx in
                                        TodoRow(todo: $todos[idx])
                                            .listRowSeparator(.hidden)
                                            .listRowBackground(Color.clear)
                                    }
                                    .onDelete { offsets in
                                        deleteByOffsets(offsets, within: displayedIndices)
                                    }
                                }
                                .listStyle(.plain)
                                .modifier(HideListBackground())
                            }
                        }
                    }
                }
                .padding(.vertical, 12)
            }
            .navigationTitle("Todos")
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    EditButton()
                        .tint(.white)
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        clearCompleted()
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "checkmark.circle")
                            Text("Clear Done")
                        }
                    }
                    .tint(.white)
                    .disabled(!displayedIndices.contains(where: { todos[$0].isCompleted }))
                }
            }
        }
    }

    private func addTodo() {
        let trimmed = newTodoTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
            todos.insert(TodoItem(title: trimmed, isCompleted: false, date: newTodoDate), at: 0)
        }
        newTodoTitle = ""
        newTodoDate = selectedDate
    }

    private func deleteTodos(at offsets: IndexSet) {
        withAnimation(.easeInOut) {
            todos.remove(atOffsets: offsets)
        }
    }

    private func clearCompleted() {
        withAnimation(.easeInOut) {
            if viewMode == .all {
                todos.removeAll(where: { $0.isCompleted })
            } else {
                let cal = Calendar.current
                todos.removeAll(where: { $0.isCompleted && cal.isDate($0.date, inSameDayAs: selectedDate) })
            }
        }
    }

    // MARK: - Filtering & Grouping
    private var displayedIndices: [Int] {
        let cal = Calendar.current
        if viewMode == .all {
            return todos.indices.sorted(by: { todos[$0].date > todos[$1].date })
        } else {
            return todos.indices
                .filter { cal.isDate(todos[$0].date, inSameDayAs: selectedDate) }
                .sorted(by: { todos[$0].date > todos[$1].date })
        }
    }

    private var groupedDisplayedIndices: [(Date, [Int])] {
        let cal = Calendar.current
        let groups = Dictionary(grouping: displayedIndices) { idx in
            cal.startOfDay(for: todos[idx].date)
        }
        return groups
            .map { ($0.key, $0.value.sorted(by: { todos[$0].date > todos[$1].date })) }
            .sorted(by: { $0.0 > $1.0 })
    }

    private static let dateFormatter: DateFormatter = {
        let df = DateFormatter()
        df.dateStyle = .medium
        return df
    }()

    private func deleteByOffsets(_ offsets: IndexSet, within indices: [Int]) {
        let concrete = offsets.map { indices[$0] }.sorted(by: >)
        withAnimation(.easeInOut) {
            for idx in concrete { todos.remove(at: idx) }
        }
    }
}

// MARK: - Row View
private struct TodoRow: View {
    @Binding var todo: ContentView.TodoItem

    var body: some View {
        HStack(spacing: 12) {
            Button {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
                    todo.isCompleted.toggle()
                }
            } label: {
                Image(systemName: todo.isCompleted ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 22))
                    .foregroundStyle(todo.isCompleted ? .green : .white.opacity(0.9))
            }
            .buttonStyle(.plain)

            TextField("Todo title", text: $todo.title)
                .textFieldStyle(.plain)
                .font(.headline)
                .foregroundStyle(.white)
                .strikethrough(todo.isCompleted, color: .white.opacity(0.8))
                .opacity(todo.isCompleted ? 0.75 : 1)

            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color.white.opacity(0.14))
                .shadow(color: .black.opacity(0.12), radius: 10, x: 0, y: 6)
        )
        .contentShape(Rectangle())
    }
}

// MARK: - Helpers
private struct HideListBackground: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 16.0, *) {
            content
                .scrollContentBackground(.hidden)
                .background(Color.clear)
        } else {
            content
                .background(Color.clear)
        }
    }
}

#Preview {
    ContentView()
}
