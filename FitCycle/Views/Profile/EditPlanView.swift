import SwiftUI

struct EditPlanView: View {
    let plan:    Plan
    let profile: UserProfile?

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss)      private var dismiss

    @State private var targetWeightKg: Double
    @State private var duration:       PlanDuration
    @State private var cheatEnabled:   Bool
    @State private var cheatWeekday:   Int
    @State private var ifEnabled:      Bool
    @State private var ifMode:         IFMode

    @State private var validationAlert:    String?
    @State private var showShortDuration = false

    private let engine = CalculationEngine()

    init(plan: Plan, profile: UserProfile?) {
        self.plan    = plan
        self.profile = profile
        _targetWeightKg = State(initialValue: plan.targetWeightKg)
        _duration       = State(initialValue: plan.duration)
        _cheatEnabled   = State(initialValue: plan.cheatDayEnabled)
        _cheatWeekday   = State(initialValue: plan.cheatDayWeekday ?? 7)
        let currentIF = plan.intermittentFastingMode
        _ifEnabled = State(initialValue: currentIF.map { $0 != IFMode.none } ?? false)
        _ifMode    = State(initialValue: currentIF == IFMode.twentyFour ? .twentyFour : .sixteenEight)
    }

    // MARK: - Body

    var body: some View {
        Form {
            targetSection
            durationSection
            cheatDaySection
            ifSection

            if let err = validationAlert {
                Section {
                    Label(err, systemImage: "exclamationmark.triangle.fill")
                        .font(.caption)
                        .foregroundStyle(Color("BurnColor"))
                }
            }
        }
        .navigationTitle(FitCycleLocalization.string("修改周期"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button(FitCycleLocalization.string("保存")) { attemptSave() }
                    .fontWeight(.semibold)
            }
        }
        .alert(FitCycleLocalization.string("周期时间较短"), isPresented: $showShortDuration) {
            Button(FitCycleLocalization.string("仍然保存"), role: .destructive) { commitSave() }
            Button(FitCycleLocalization.string("取消"), role: .cancel) {}
        } message: {
            let daysPassed = Calendar.current.dateComponents([.day], from: plan.startDate, to: Date()).day ?? 0
            Text(String(format: FitCycleLocalization.string("新周期总天数（%lld天）少于已过天数（%lld天），保存后周期将显示为已超时。"), duration.days, daysPassed))
        }
    }

    // MARK: - Sections

    private var targetSection: some View {
        Section(FitCycleLocalization.string("目标体重")) {
            HStack {
                Text(FitCycleLocalization.string("目标体重"))
                Spacer()
                TextField("65.0", value: $targetWeightKg, format: .number)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
                    .frame(width: 64)
                Text("kg").foregroundStyle(.secondary)
                Stepper("", value: $targetWeightKg, in: 30...200, step: 0.5).labelsHidden()
            }

            if let p = profile {
                let bmi = engine.calculateBMI(weightKg: targetWeightKg, heightCm: p.heightCm)
                HStack {
                    Text(FitCycleLocalization.string("目标 BMI"))
                    Spacer()
                    Text(String(format: "%.1f", bmi))
                        .foregroundStyle(bmi < 18.5 ? Color("BurnColor") : .secondary)
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }
        }
    }

    private var durationSection: some View {
        Section(FitCycleLocalization.string("周期长度")) {
            Picker(FitCycleLocalization.string("周期"), selection: $duration) {
                ForEach(PlanDuration.allCases, id: \.self) { d in
                    Text(d.editLabel).tag(d)
                }
            }

            let daysPassed = max(0, Calendar.current.dateComponents([.day], from: plan.startDate, to: Date()).day ?? 0)
            let remaining  = duration.days - daysPassed
            HStack {
                Text(FitCycleLocalization.string("剩余天数"))
                Spacer()
                Text(remaining > 0 ? String(format: FitCycleLocalization.string("%lld 天"), remaining) : FitCycleLocalization.string("已超时"))
                    .foregroundStyle(remaining > 0 ? .secondary : Color("BurnColor"))
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
    }

    private var cheatDaySection: some View {
        Section(FitCycleLocalization.string("放纵日")) {
            Toggle(FitCycleLocalization.string("启用放纵日"), isOn: $cheatEnabled)
            if cheatEnabled {
                Picker(FitCycleLocalization.string("放纵日"), selection: $cheatWeekday) {
                    ForEach(1...7, id: \.self) { wd in
                        Text(weekdayName(wd)).tag(wd)
                    }
                }
            }
        }
    }

    private var ifSection: some View {
        Section(FitCycleLocalization.string("轻断食模式")) {
            Toggle(FitCycleLocalization.string("启用轻断食"), isOn: $ifEnabled)
            if ifEnabled {
                Picker(FitCycleLocalization.string("模式"), selection: $ifMode) {
                    Text(FitCycleLocalization.string("16+8 轻断食")).tag(IFMode.sixteenEight)
                    Text(FitCycleLocalization.string("20+4 进阶断食")).tag(IFMode.twentyFour)
                }
                .pickerStyle(.segmented)

                let window = ifMode == .sixteenEight ? "12:00 – 20:00" : "14:00 – 18:00"
                Text(String(format: FitCycleLocalization.string("默认进食窗口：%@（可在提醒设置中自定义）"), window))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    // MARK: - Save Logic

    private func attemptSave() {
        validationAlert = nil

        guard let prof = profile else { commitSave(); return }

        let age  = Calendar.current.dateComponents([.year], from: prof.birthDate, to: Date()).year ?? 30
        let bmr  = engine.calculateBMR(weightKg: plan.startWeightKg, heightCm: prof.heightCm, age: age, gender: prof.gender)
        let tdee = bmr * prof.activityLevel.coefficient

        let result = engine.validatePlan(
            currentWeightKg: plan.startWeightKg,
            targetWeightKg:  targetWeightKg,
            heightCm:        prof.heightCm,
            age:             age,
            gender:          prof.gender,
            durationDays:    duration.days,
            tdee:            tdee
        )

        switch result {
        case .valid(let adjusted):
            if let adj = adjusted {
                let limit = Int(adj)
                let floor = prof.gender == .female ? 1200 : 1500
                validationAlert = String(
                    format: FitCycleLocalization.string("每日摄入上限低于安全下限，已自动调整为 %lld kcal（原 %lld kcal）"),
                    Int64(floor),
                    Int64(limit)
                )
            }
            checkDurationThenSave()

        case .invalidBMI(let bmi):
            validationAlert = String(format: FitCycleLocalization.string("目标体重对应 BMI %.1f 低于安全下限 18.5，请提高目标体重"), bmi)

        case .excessiveWeeklyLoss(let rate, _):
            validationAlert = String(format: FitCycleLocalization.string("周减重速度 %.2f%% 超过安全上限 1.5%%，请延长周期或提高目标体重"), rate)

        case .invalidAge:
            validationAlert = FitCycleLocalization.string("年龄不符合计划要求")
        }
    }

    private func checkDurationThenSave() {
        let daysPassed = max(0, Calendar.current.dateComponents([.day], from: plan.startDate, to: Date()).day ?? 0)
        if duration.days <= daysPassed {
            showShortDuration = true
        } else {
            commitSave()
        }
    }

    private func commitSave() {
        let ifChanged    = plan.intermittentFastingMode != (ifEnabled ? ifMode : nil)
        let cheatChanged = plan.cheatDayEnabled != cheatEnabled || plan.cheatDayWeekday != (cheatEnabled ? cheatWeekday : plan.cheatDayWeekday)

        plan.targetWeightKg          = targetWeightKg
        plan.duration                = duration
        plan.cheatDayEnabled         = cheatEnabled
        plan.cheatDayWeekday         = cheatEnabled ? cheatWeekday : nil
        plan.intermittentFastingMode = ifEnabled ? ifMode : nil

        if ifChanged || cheatChanged {
            Task { await NotificationService.shared.scheduleAllReminders() }
        }

        dismiss()
    }

    // MARK: - Helpers

    private func weekdayName(_ n: Int) -> String {
        [
            FitCycleLocalization.string("周一"),
            FitCycleLocalization.string("周二"),
            FitCycleLocalization.string("周三"),
            FitCycleLocalization.string("周四"),
            FitCycleLocalization.string("周五"),
            FitCycleLocalization.string("周六"),
            FitCycleLocalization.string("周日")
        ][max(0, min(n - 1, 6))]
    }
}

private extension PlanDuration {
    var editLabel: String {
        switch self {
        case .d7:  return FitCycleLocalization.string("7 天")
        case .d14: return FitCycleLocalization.string("14 天")
        case .d21: return FitCycleLocalization.string("21 天")
        case .m1:  return FitCycleLocalization.string("1 个月（30天）")
        case .m3:  return FitCycleLocalization.string("3 个月（90天）")
        case .m6:  return FitCycleLocalization.string("6 个月（180天）")
        case .m12: return FitCycleLocalization.string("12 个月（365天）")
        }
    }
}
