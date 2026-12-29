import SwiftUI

struct RootView: View {
    @EnvironmentObject private var store: CalendarStore
    @Environment(\.scenePhase) private var scenePhase
    var body: some View {
        TabView {
            TodayView()
                .tabItem { Label("اليوم", systemImage: "calendar.day.timeline.leading") }
            MonthView()
                .tabItem { Label("الشهر", systemImage: "calendar") }
            TasksView()
                .tabItem { Label("المهام", systemImage: "checklist") }
            SettingsView()
                .tabItem { Label("الإعدادات", systemImage: "gearshape.fill") }
        }
        .tint(Brand.accent)
        .environment(\.layoutDirection, .rightToLeft)
        .preferredColorScheme(store.colorScheme)
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { Task { await store.refresh() } }
        }
    }
}

// MARK: اليوم
struct TodayView: View {
    @EnvironmentObject private var store: CalendarStore
    @Environment(\.colorScheme) private var scheme
    @State private var editing: TaskItem?

    private var today: [TaskItem] {
        store.tasks.filter { Calendar.current.isDateInToday($0.date) }
    }
    private var overdue: [TaskItem] {
        store.tasks.filter { !$0.done && $0.date < Calendar.current.startOfDay(for: Date()) }
    }
    private var upcoming: [TaskItem] {
        store.tasks.filter { !$0.done && $0.date > Calendar.current.startOfDay(for: Date()).addingTimeInterval(86400) }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("اليوم").font(.system(size: 34, weight: .bold)).foregroundStyle(Brand.deep)
                        Text(Fmt.dayTitle(Date())).foregroundStyle(Brand.muted(scheme))
                    }
                    HeroCard(next: store.tasks.first { !$0.done && $0.date >= Date() },
                             doneToday: today.filter(\.done).count, totalToday: today.count)
                    LegendRow()
                    HStack(spacing: 12) {
                        StatTile(title: "مهام اليوم", value: "\(today.filter { !$0.done }.count)", color: Brand.accent)
                        StatTile(title: "يحتاجك", value: "\(store.tasks.filter { !$0.done && $0.priority == .red }.count)",
                                 color: Priority.red.color)
                    }
                    if !overdue.isEmpty {
                        SectionHeader(title: "فات موعدها", count: overdue.count)
                        ForEach(overdue) { task in card(task) }
                    }
                    SectionHeader(title: "مهام اليوم", count: today.count)
                    if today.isEmpty {
                        EmptyState(icon: "checkmark.circle", title: "يومك فاضي",
                                   subtitle: "ما في مهام مجدولة اليوم")
                    } else {
                        ForEach(today) { task in card(task) }
                    }
                    if !upcoming.isEmpty {
                        SectionHeader(title: "اللي جاي", count: upcoming.count)
                        ForEach(upcoming.prefix(5)) { task in card(task) }
                    }
                    Text(store.syncNote).font(.footnote).foregroundStyle(Brand.muted(scheme))
                }
                .padding(Brand.pagePadding)
            }
            .background(Brand.background(scheme))
            .navigationBarHidden(true)
            .refreshable { await store.refresh() }
            .sheet(item: $editing) { task in EditTaskView(task: task) }
        }
    }

    private func card(_ task: TaskItem) -> some View {
        TaskCard(task: task,
                 onApprove: { store.approve(task) },
                 onEdit: { editing = task },
                 onDone: { store.markDone(task) },
                 onPostpone: { store.postpone(task) },
                 onReopen: { store.reopen(task) },
                 onDelete: { store.delete(task) },
                 onPostponeHours: { store.postpone(task, hours: $0) })
    }
}

// MARK: الشهر
struct MonthView: View {
    @EnvironmentObject private var store: CalendarStore
    @Environment(\.colorScheme) private var scheme
    @State private var month = Date()
    @State private var selected = Date()
    @State private var editing: TaskItem?

    private var cal: Calendar { var c = Calendar(identifier: .gregorian); c.firstWeekday = 1; return c }
    private var days: [Date?] {
        guard let range = cal.range(of: .day, in: .month, for: month),
              let first = cal.date(from: cal.dateComponents([.year, .month], from: month)) else { return [] }
        let lead = cal.component(.weekday, from: first) - 1
        var result: [Date?] = Array(repeating: nil, count: lead)
        for d in range { result.append(cal.date(byAdding: .day, value: d - 1, to: first)) }
        return result
    }
    private func tasks(on day: Date) -> [TaskItem] {
        store.tasks.filter { cal.isDate($0.date, inSameDayAs: day) }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        Text(Fmt.monthTitle(month)).font(.system(size: 30, weight: .bold))
                            .foregroundStyle(Brand.deep)
                        Spacer()
                        Button("اليوم") { month = Date(); selected = Date() }
                            .font(.subheadline.weight(.semibold))
                            .frame(minHeight: 44)
                        Button { shift(-1) } label: { Image(systemName: "chevron.right") }
                            .frame(width: 44, height: 44)
                        Button { shift(1) } label: { Image(systemName: "chevron.left") }
                            .frame(width: 44, height: 44)
                    }
                    .foregroundStyle(Brand.accent)

                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 7), spacing: 6) {
                        ForEach(["أحد", "اثنين", "ثلاثاء", "أربعاء", "خميس", "جمعة", "سبت"], id: \.self) { name in
                            Text(name).font(.caption.weight(.semibold)).foregroundStyle(Brand.muted(scheme))
                        }
                        ForEach(Array(days.enumerated()), id: \.offset) { _, day in
                            if let day {
                                dayCell(day)
                            } else {
                                Color.clear.frame(height: 46)
                            }
                        }
                    }
                    .padding(12)
                    .background(Brand.surface(scheme),
                                in: RoundedRectangle(cornerRadius: Brand.cardRadius, style: .continuous))

                    Text(Fmt.dayTitle(selected)).font(.title3.bold()).foregroundStyle(Brand.ink(scheme))
                    let dayTasks = tasks(on: selected)
                    if dayTasks.isEmpty {
                        EmptyState(icon: "calendar.badge.clock", title: "ما في مهام",
                                   subtitle: "اضغط أي يوم لعرض مهامه")
                    } else {
                        ForEach(dayTasks) { task in
                            TaskCard(task: task,
                                     onApprove: { store.approve(task) },
                                     onEdit: { editing = task },
                                     onDone: { store.markDone(task) },
                                     onPostpone: { store.postpone(task) },
                 onReopen: { store.reopen(task) },
                 onDelete: { store.delete(task) },
                 onPostponeHours: { store.postpone(task, hours: $0) })
                        }
                    }
                }
                .padding(Brand.pagePadding)
            }
            .background(Brand.background(scheme))
            .navigationBarHidden(true)
            .sheet(item: $editing) { task in EditTaskView(task: task) }
        }
    }

    private func dayCell(_ day: Date) -> some View {
        let isToday = cal.isDateInToday(day)
        let isSelected = cal.isDate(day, inSameDayAs: selected)
        let dayTasks = tasks(on: day)
        return Button { selected = day } label: {
            VStack(spacing: 3) {
                Text("\(cal.component(.day, from: day))")
                    .font(.body.weight(isToday || isSelected ? .bold : .regular))
                    .foregroundStyle(isSelected ? .white : Brand.ink(scheme))
                    .frame(width: 34, height: 34)
                    .background(isSelected ? Brand.accent : (isToday ? Brand.mint : .clear), in: Circle())
                HStack(spacing: 3) {
                    ForEach(Array(Set(dayTasks.map(\.priority))).sorted { $0.rawValue < $1.rawValue }, id: \.self) { p in
                        Circle().fill(p.color).frame(width: 6, height: 6)
                    }
                }
                .frame(height: 6)
            }
            .frame(height: 46)
        }
        .buttonStyle(.plain)
    }

    private func shift(_ months: Int) {
        month = cal.date(byAdding: .month, value: months, to: month) ?? month
    }
}

// MARK: المهام
struct TasksView: View {
    @EnvironmentObject private var store: CalendarStore
    @Environment(\.colorScheme) private var scheme
    @State private var query = ""
    @State private var filter: Priority?
    @State private var editing: TaskItem?
    @State private var adding = false
    @State private var hideDone = false

    private var shown: [TaskItem] {
        store.tasks.filter { t in
            (!hideDone || !t.done) &&
            (filter == nil || t.priority == filter) &&
            (query.isEmpty || t.title.contains(query) || t.detail.contains(query) || t.project.contains(query))
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        Text("المهام").font(.system(size: 34, weight: .bold)).foregroundStyle(Brand.deep)
                        Spacer()
                        Button { adding = true } label: {
                            Image(systemName: "plus.circle.fill").font(.title2)
                        }
                        .frame(width: 44, height: 44)
                        .foregroundStyle(Brand.accent)
                    }
                    Toggle("إخفاء المنتهية", isOn: $hideDone)
                        .font(.subheadline.weight(.semibold))
                        .tint(Brand.accent)
                    HStack(spacing: 8) {
                        chip(nil, "الكل")
                        ForEach(Priority.allCases) { p in chip(p, p.shortLabel) }
                    }
                    if shown.isEmpty {
                        EmptyState(icon: "magnifyingglass", title: "ما لقينا شي",
                                   subtitle: "جرّب بحث أو فلتر ثاني، أو أضف مهمة جديدة")
                    } else {
                        ForEach(shown) { task in
                            TaskCard(task: task,
                                     onApprove: { store.approve(task) },
                                     onEdit: { editing = task },
                                     onDone: { store.markDone(task) },
                                     onPostpone: { store.postpone(task) },
                 onReopen: { store.reopen(task) },
                 onDelete: { store.delete(task) },
                 onPostponeHours: { store.postpone(task, hours: $0) })
                        }
                    }
                }
                .padding(Brand.pagePadding)
            }
            .background(Brand.background(scheme))
            .navigationBarHidden(true)
            .searchable(text: $query, prompt: "ابحث في المهام")
            .refreshable { await store.refresh() }
            .sheet(item: $editing) { task in EditTaskView(task: task) }
            .sheet(isPresented: $adding) { AddTaskView() }
        }
    }

    private func chip(_ p: Priority?, _ title: String) -> some View {
        Button { filter = p } label: {
            Text(title).font(.subheadline.weight(.semibold))
                .padding(.horizontal, 14).frame(minHeight: 38)
                .foregroundStyle(filter == p ? .white : Brand.ink(scheme))
                .background(filter == p ? (p?.color ?? Brand.accent) : Brand.surface(scheme), in: Capsule())
        }
        .buttonStyle(.plain)
    }
}

// MARK: تعديل / إضافة
struct EditTaskView: View {
    @EnvironmentObject private var store: CalendarStore
    @Environment(\.dismiss) private var dismiss
    @State var task: TaskItem
    var body: some View {
        NavigationStack {
            Form {
                Section("المهمة") {
                    TextField("العنوان", text: $task.title)
                    TextField("التفاصيل", text: $task.detail, axis: .vertical)
                    TextField("المشروع", text: $task.project)
                }
                Section("الموعد والأولوية") {
                    DatePicker("التاريخ والوقت", selection: $task.date)
                    Picker("الأولوية", selection: $task.priority) {
                        ForEach(Priority.allCases) { p in
                            Label(p.label, systemImage: "circle.fill").foregroundStyle(p.color).tag(p)
                        }
                    }
                }
                Section {
                    SendToKaylaButton(task: task)
                    Text("«أرسل لكايلا» يفتح إيميلًا جاهزًا بنص المهمة لبريد كايلا، وانت تضغط إرسال. التعديل نفسه ينحفظ على جوالك بس، ما يغيّر Google Calendar.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            .navigationTitle("تعديل المهمة")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("إلغاء") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("حفظ") { store.edit(task); dismiss() }
                        .disabled(task.title.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
    }
}

struct AddTaskView: View {
    @EnvironmentObject private var store: CalendarStore
    @Environment(\.dismiss) private var dismiss
    @State private var title = ""
    @State private var detail = ""
    @State private var project = ""
    @State private var date = Date().addingTimeInterval(3600)
    @State private var priority: Priority = .orange
    @State private var icon = "calendar"
    private let icons = ["calendar", "briefcase.fill", "play.rectangle.fill", "moon.stars.fill",
                         "airplane", "gift.fill", "phone.fill", "cart.fill", "heart.fill", "star.fill"]
    var body: some View {
        NavigationStack {
            Form {
                Section("المهمة") {
                    TextField("العنوان", text: $title)
                    TextField("التفاصيل", text: $detail, axis: .vertical)
                    TextField("المشروع", text: $project)
                }
                Section("الموعد والأولوية") {
                    DatePicker("التاريخ والوقت", selection: $date)
                    Picker("الأولوية", selection: $priority) {
                        ForEach(Priority.allCases) { p in Text(p.label).tag(p) }
                    }
                }
                Section("أيقونة وموعد سريع") {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(icons, id: \.self) { name in
                                Button { icon = name } label: {
                                    Image(systemName: name).font(.title3)
                                        .frame(width: 48, height: 48)
                                        .foregroundStyle(icon == name ? .white : Brand.accent)
                                        .background(icon == name ? Brand.accent : Brand.mint.opacity(0.6),
                                                    in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    HStack(spacing: 8) {
                        Button("بعد ساعة") { date = Date().addingTimeInterval(3600) }
                        Button("الليلة 9م") {
                            date = Calendar.current.date(bySettingHour: 21, minute: 0, second: 0, of: Date()) ?? date
                        }
                        Button("بكرة 9ص") {
                            let t = Calendar.current.date(byAdding: .day, value: 1, to: Date()) ?? Date()
                            date = Calendar.current.date(bySettingHour: 9, minute: 0, second: 0, of: t) ?? date
                        }
                    }
                    .font(.subheadline.weight(.semibold))
                    .buttonStyle(.bordered)
                    .tint(Brand.accent)
                }
                Section {
                    SendToKaylaButton(task: TaskItem(id: "draft", title: title, detail: detail,
                                                     date: date, priority: priority,
                                                     project: project, icon: icon))
                        .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
                    Text("يفتح إيميلًا جاهزًا لبريد كايلا بنص المهمة وانت تضغط إرسال. واضغط «إضافة» فوق لحفظها على جوالك.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            .navigationTitle("مهمة جديدة")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("إلغاء") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("إضافة") {
                        store.add(title: title, detail: detail, date: date,
                                  priority: priority, project: project, icon: icon)
                        dismiss()
                    }
                    .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
    }
}

// MARK: الإعدادات
struct SettingsView: View {
    @EnvironmentObject private var store: CalendarStore
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        NavigationStack {
            Form {
                Section("المظهر") {
                    Picker("الوضع", selection: $store.appearance) {
                        Text("تلقائي").tag("auto")
                        Text("فاتح").tag("light")
                        Text("ليلي").tag("dark")
                    }
                    .pickerStyle(.segmented)
                }
                Section("المزامنة") {
                    Label(store.syncNote, systemImage: "arrow.triangle.2.circlepath")
                    Button("حدّث البيانات الحين") { Task { await store.refresh() } }
                    Text("المهام توصل من كايلا باتجاه واحد. اعتمادك وتم وتأجيلك ينحفظ على جوالك بس ولا يغيّر Google Calendar. عشان يوصلها شي، اضغط «أرسل لكايلا» في بطاقة المهمة — يفتح إيميلًا جاهزًا لبريدها وانت ترسله بنفسك.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                Section("الإشعارات والودجت") {
                    Picker("تنبيه قبل المهمة بـ", selection: $store.reminderLead) {
                        Text("ربع ساعة").tag(900)
                        Text("ساعة").tag(3600)
                        Text("يوم").tag(86400)
                    }
                    Button("فعّل الإشعارات") { Notifications.request() }
                    Text("الودجت: اضغط مطولاً على الشاشة الرئيسية أو شاشة القفل وأضف «كلندر الشغل».")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                Section("الألوان") {
                    ForEach(Priority.allCases) { p in
                        HStack {
                            Circle().fill(p.color).frame(width: 12, height: 12)
                            Text(p.label)
                        }
                    }
                }
                Section {
                    Text("\(Brand.appName) — نسخة 1.1").font(.footnote).foregroundStyle(.secondary)
                }
            }
            .navigationTitle("الإعدادات")
        }
        .environment(\.layoutDirection, .rightToLeft)
    }
}
