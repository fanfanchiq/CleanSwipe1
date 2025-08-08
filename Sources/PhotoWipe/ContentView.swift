import SwiftUI
import Photos
import UIKit

struct ContentView: View {
    @StateObject private var access = PhotoAccessManager()
    @StateObject private var vm = CardStackViewModel()

    @State private var showConfirm = false
    @State private var showMonthPicker = false

    var body: some View {
        NavigationStack {
            Group {
                switch access.state {
                case .unknown:
                    VStack(spacing: 16) {
                        Text("Нужен доступ к фото, чтобы продолжить")
                        Button("Разрешить доступ") {
                            access.requestAccess {
                                if access.state == .authorized || access.state == .limited {
                                    vm.load()
                                }
                            }
                        }
                    }
                case .denied:
                    VStack(spacing: 12) {
                        Text("Доступ к фото запрещён")
                        Button("Открыть Настройки") {
                            if let url = URL(string: UIApplication.openSettingsURLString) {
                                UIApplication.shared.open(url)
                            }
                        }
                    }
                case .authorized, .limited:
                    mainDeckView
                }
            }
            .navigationTitle("Галерея — \(monthName(vm.currentMonth)) \(vm.currentYear)")
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button {
                        showMonthPicker.toggle()
                    } label: {
                        Image(systemName: "calendar")
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        vm.undoLast()
                    } label: {
                        Image(systemName: "arrow.uturn.backward")
                    }.disabled(vm.processedCount == 0)
                }
            }
            .sheet(isPresented: $showMonthPicker) {
                MonthPickerView(month: $vm.currentMonth, year: $vm.currentYear) {
                    vm.load()
                }
            }
            .onAppear {
                if access.state == .authorized || access.state == .limited {
                    vm.load()
                }
            }
            .alert("Удалить \(vm.toDelete.count) фото?", isPresented: $showConfirm) {
                Button("Удалить", role: .destructive) {
                    vm.confirmDeletion { ok, err in
                        if !ok, let err {
                            print("Delete error: \(err)")
                        } else {
                            vm.load()
                        }
                    }
                }
                Button("Отмена", role: .cancel) {}
            } message: {
                Text("Действие нельзя отменить. Оставленные: \(vm.kept.count).")
            }
        }
    }

    private var mainDeckView: some View {
        ZStack {
            if vm.isLoading {
                ProgressView("Загружаем фото...")
            } else if vm.deck.isEmpty && vm.totalCount == 0 {
                ContentUnavailableView("Нет фото", systemImage: "photo", description: Text("За выбранный период фотографий не найдено."))
            } else {
                VStack(spacing: 12) {
                    progressBar
                    ZStack {
                        ForEach(Array(vm.deck.prefix(10)).reversed(), id: \.id) { card in
                            SwipeCardView(
                                card: card,
                                onSwipeLeft:  { vm.swipe(card, keep: false) },
                                onSwipeRight: { vm.swipe(card, keep: true) }
                            )
                            .padding(.horizontal, 12)
                            .frame(maxHeight: .infinity)
                        }
                    }
                    HStack {
                        Button {
                            if let top = vm.deck.first { vm.swipe(top, keep: false) }
                        } label: {
                            Label("Удалить", systemImage: "trash")
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.red)

                        Spacer()

                        Button {
                            if let top = vm.deck.first { vm.swipe(top, keep: true) }
                        } label: {
                            Label("Оставить", systemImage: "checkmark.circle")
                        }
                        .buttonStyle(.borderedProminent)

                    }
                    .padding(.horizontal)

                    Button {
                        showConfirm = true
                    } label: {
                        Text("Удалить выбранные (\(vm.toDelete.count))")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .disabled(vm.toDelete.isEmpty)
                    .padding(.horizontal)
                }
            }
        }
        .animation(.default, value: vm.deck.count)
    }

    private var progressBar: some View {
        VStack {
            Text("Обработано \(vm.processedCount) из \(vm.totalCount)")
                .font(.subheadline)
            ProgressView(value: Double(vm.processedCount), total: Double(max(vm.totalCount, 1)))
        }.padding(.horizontal)
    }

    private func monthName(_ m: Int) -> String {
        let df = DateFormatter()
        df.locale = Locale(identifier: "ru_RU")
        return df.monthSymbols[max(0, min(m-1, 11))].capitalized
    }
}

struct MonthPickerView: View {
    @Binding var month: Int
    @Binding var year: Int
    var onApply: () -> Void

    @Environment(\.dismiss) private var dismiss

    private let years: [Int] = {
        let cur = Calendar.current.component(.year, from: Date())
        return Array((cur-10)...cur)
    }()

    var body: some View {
        NavigationStack {
            Form {
                Picker("Месяц", selection: $month) {
                    ForEach(1...12, id: \.self) { i in
                        Text(monthName(i)).tag(i)
                    }
                }
                Picker("Год", selection: $year) {
                    ForEach(years, id: \.self) { y in
                        Text("\(y)").tag(y)
                    }
                }
                Section(footer: Text("Выборка перемешивается случайным образом.")) { EmptyView() }
            }
            .navigationTitle("Выбор периода")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Применить") {
                        onApply()
                        dismiss()
                    }
                }
                ToolbarItem(placement: .cancellationAction) {
                    Button("Отмена") { dismiss() }
                }
            }
        }
    }

    private func monthName(_ m: Int) -> String {
        let df = DateFormatter()
        df.locale = Locale(identifier: "ru_RU")
        return df.monthSymbols[max(0, min(m-1, 11))].capitalized
    }
}
