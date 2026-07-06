import SwiftUI
import SwiftData
import UIKit

// MARK: - MilestoneType UI helpers (used in Celebration + AchievementsView)

extension MilestoneType {
    var symbolName: String {
        switch self {
        // First-time
        case .firstLog:      return "star.fill"
        case .firstExercise: return "figure.run.circle.fill"
        case .firstWeight:   return "scalemass.fill"
        case .activeDay:     return "sun.max.fill"
        case .allMeals:      return "fork.knife.circle.fill"
        // Progress
        case .progress1:     return "1.circle.fill"
        case .progress3:     return "3.circle.fill"
        case .progress5:     return "checkmark.circle.fill"
        case .progress10:    return "seal.fill"
        case .progress25:    return "chart.line.uptrend.xyaxis.circle.fill"
        case .progress50:    return "medal.fill"
        case .progress75:    return "trophy.fill"
        case .progress90:    return "sparkles"
        case .progress100:   return "crown.fill"
        // Streak
        case .streak3:       return "clock.arrow.circlepath"
        case .streak7:       return "flame"
        case .streak14:      return "flame.circle.fill"
        case .streak21:      return "flame.fill"
        case .streak30:      return "calendar.circle.fill"
        case .streak50:      return "bolt.fill"
        case .streak60:      return "bolt.circle"
        case .streak90:      return "calendar.badge.clock"
        case .streak100:     return "bolt.circle.fill"
        // Log counts
        case .logs10:        return "doc.fill"
        case .logs50:        return "doc.text.fill"
        case .logs100:       return "book.fill"
        case .logs200:       return "books.vertical.fill"
        case .logs365:       return "text.book.closed.fill"
        case .logs500:       return "archivebox.fill"
        case .logs1000:      return "shippingbox.fill"
        // Exercise counts
        case .exercise5:     return "figure.run"
        case .exercise20:    return "figure.run.circle"
        case .exercise50:    return "dumbbell.fill"
        case .exercise100:   return "figure.strengthtraining.traditional"
        case .exercise200:   return "figure.highintensity.intervaltraining"
        // Weight loss
        case .weightLoss1:   return "minus.circle.fill"
        case .weightLoss2:   return "arrow.down.forward.circle.fill"
        case .weightLoss3:   return "arrow.down.circle.fill"
        case .weightLoss5:   return "chart.line.downtrend.xyaxis"
        case .weightLoss7:   return "chart.line.downtrend.xyaxis.circle"
        case .weightLoss10:  return "chart.line.downtrend.xyaxis.circle.fill"
        case .weightLoss15:  return "figure.arms.open"
        case .weightLoss20:  return "trophy"
        case .weightLoss30:  return "trophy.fill"
        case .weightLoss40:  return "crown"
        case .weightLoss50:  return "crown.fill"
        // Diet habits
        case .earlyBreakfast3: return "sunrise.fill"
        case .earlyBreakfast7: return "sun.max.circle.fill"
        case .perfectDay:      return "checkmark.seal.fill"
        // Exercise variety & frequency
        case .exerciseVariety3: return "figure.archery"
        case .exerciseVariety5: return "figure.mixed.cardio"
        case .weeklyActive:     return "calendar.badge.checkmark"
        // Data completeness
        case .dataFullWeek: return "7.circle.fill"
        case .dataFullMonth: return "30.circle.fill"
        // Cycle milestones
        case .cycleComplete: return "graduationcap.fill"
        case .secondCycle:   return "arrow.2.circlepath"
        case .thirdCycle:    return "arrow.triangle.2.circlepath"
        }
    }

    var displayName: String {
        let key = "achievement.name.\(rawValue)"
        return FitCycleLocalization.string(key)
    }

    var badgeColor: Color {
        switch self {
        case .firstLog, .firstExercise, .firstWeight, .activeDay, .allMeals:
            return Color("MilestoneColor")
        case .progress1, .progress3, .progress5, .progress10:
            return Color("IntakeColor")
        case .progress25:
            return Color("BurnColor")
        case .progress50, .progress75, .progress90, .progress100:
            return Color("MilestoneColor")
        case .streak3, .streak7, .streak14, .streak21:
            return Color("BurnColor")
        case .streak30, .streak50, .streak60, .streak90, .streak100:
            return .red
        case .logs10, .logs50, .logs100, .logs200, .logs365, .logs500, .logs1000:
            return Color("IntakeColor")
        case .exercise5, .exercise20, .exercise50, .exercise100, .exercise200:
            return Color("BurnColor")
        case .weightLoss1, .weightLoss2, .weightLoss3, .weightLoss5, .weightLoss7, .weightLoss10,
             .weightLoss15, .weightLoss20, .weightLoss30, .weightLoss40, .weightLoss50:
            return Color("WeightColor")
        case .earlyBreakfast3, .earlyBreakfast7:
            return Color("MilestoneColor")
        case .perfectDay:
            return Color("MilestoneColor")
        case .exerciseVariety3, .exerciseVariety5, .weeklyActive:
            return Color("BurnColor")
        case .dataFullWeek, .dataFullMonth:
            return Color("IntakeColor")
        case .cycleComplete, .secondCycle, .thirdCycle:
            return Color("MilestoneColor")
        }
    }
}

// MARK: - Private celebration config

private extension MilestoneType {
    var celebrationTitle: String {
        switch self {
        case .firstLog:      return FitCycleLocalization.string("初次记录！")
        case .firstExercise: return FitCycleLocalization.string("初次运动！")
        case .firstWeight:   return FitCycleLocalization.string("初次称重！")
        case .activeDay:     return FitCycleLocalization.string("饮食+运动双全！")
        case .allMeals:      return FitCycleLocalization.string("一日四餐全记录！")
        case .progress1:     return FitCycleLocalization.string("完成 1% 目标！")
        case .progress3:     return FitCycleLocalization.string("完成 3% 目标！")
        case .progress5:     return FitCycleLocalization.string("完成 5% 目标！")
        case .progress10:    return FitCycleLocalization.string("完成 10% 目标！")
        case .progress25:    return FitCycleLocalization.string("四分之一完成！")
        case .progress50:    return FitCycleLocalization.string("已完成一半！")
        case .progress75:    return FitCycleLocalization.string("四分之三完成！")
        case .progress90:    return FitCycleLocalization.string("最后冲刺！")
        case .progress100:   return FitCycleLocalization.string("目标达成！")
        case .streak3:       return FitCycleLocalization.string("连续 3 天！")
        case .streak7:       return FitCycleLocalization.string("连续记录 7 天！")
        case .streak14:      return FitCycleLocalization.string("两周坚持！")
        case .streak21:      return FitCycleLocalization.string("习惯养成！")
        case .streak30:      return FitCycleLocalization.string("一个月坚持！")
        case .streak50:      return FitCycleLocalization.string("连续记录 50 天！")
        case .streak60:      return FitCycleLocalization.string("连续记录 60 天！")
        case .streak90:      return FitCycleLocalization.string("连续记录 90 天！")
        case .streak100:     return FitCycleLocalization.string("百日坚持！")
        case .logs10:        return FitCycleLocalization.string("记录满 10 餐！")
        case .logs50:        return FitCycleLocalization.string("记录满 50 餐！")
        case .logs100:       return FitCycleLocalization.string("记录达人！")
        case .logs200:       return FitCycleLocalization.string("记录双百！")
        case .logs365:       return FitCycleLocalization.string("记录一年！")
        case .logs500:       return FitCycleLocalization.string("记录 500 餐！")
        case .logs1000:      return FitCycleLocalization.string("记录 1000 餐！")
        case .exercise5:     return FitCycleLocalization.string("运动 5 次！")
        case .exercise20:    return FitCycleLocalization.string("运动 20 次！")
        case .exercise50:    return FitCycleLocalization.string("运动达人！")
        case .exercise100:   return FitCycleLocalization.string("运动 100 次！")
        case .exercise200:   return FitCycleLocalization.string("运动 200 次！")
        case .weightLoss1:   return FitCycleLocalization.string("减掉 1 公斤！")
        case .weightLoss2:   return FitCycleLocalization.string("减掉 2 公斤！")
        case .weightLoss3:   return FitCycleLocalization.string("减掉 3 公斤！")
        case .weightLoss5:   return FitCycleLocalization.string("减掉 5 公斤！")
        case .weightLoss7:   return FitCycleLocalization.string("减掉 7 公斤！")
        case .weightLoss10:  return FitCycleLocalization.string("减掉 10 公斤！")
        case .weightLoss15:  return FitCycleLocalization.string("减掉 15 公斤！")
        case .weightLoss20:  return FitCycleLocalization.string("减掉 20 公斤！")
        case .weightLoss30:  return FitCycleLocalization.string("减掉 30 公斤！")
        case .weightLoss40:  return FitCycleLocalization.string("减掉 40 公斤！")
        case .weightLoss50:  return FitCycleLocalization.string("减掉 50 公斤！")
        case .earlyBreakfast3:  return FitCycleLocalization.string("早起记录三天！")
        case .earlyBreakfast7:  return FitCycleLocalization.string("早起记录一周！")
        case .perfectDay:       return FitCycleLocalization.string("完美一天！")
        case .exerciseVariety3: return FitCycleLocalization.string("运动三项达成！")
        case .exerciseVariety5: return FitCycleLocalization.string("五项运动达成！")
        case .weeklyActive:     return FitCycleLocalization.string("本周运动三天！")
        case .dataFullWeek:     return FitCycleLocalization.string("全勤一周！")
        case .dataFullMonth:    return FitCycleLocalization.string("全勤一个月！")
        case .cycleComplete:    return FitCycleLocalization.string("周期圆满完成！")
        case .secondCycle:      return FitCycleLocalization.string("再次出发！")
        case .thirdCycle:       return FitCycleLocalization.string("长期主义！")
        }
    }

    var celebrationSubtitle: String {
        switch self {
        case .firstLog:      return FitCycleLocalization.string("迈出了第一步，每一步都算数")
        case .firstExercise: return FitCycleLocalization.string("动起来！运动是减脂的好帮手")
        case .firstWeight:   return FitCycleLocalization.string("开始记录体重，掌握自己的变化")
        case .activeDay:     return FitCycleLocalization.string("饮食与运动并行，事半功倍")
        case .allMeals:      return FitCycleLocalization.string("完整记录一天的饮食，掌握全貌")
        case .progress1:     return FitCycleLocalization.string("开始看到变化，继续让数据说话")
        case .progress3:     return FitCycleLocalization.string("小节点也值得庆祝，节奏已经启动")
        case .progress5:     return FitCycleLocalization.string("良好的开始！继续保持")
        case .progress10:    return FitCycleLocalization.string("进入状态了！")
        case .progress25:    return FitCycleLocalization.string("稳步前进，不错！")
        case .progress50:    return FitCycleLocalization.string("已过半程，继续加油！")
        case .progress75:    return FitCycleLocalization.string("胜利在望！")
        case .progress90:    return FitCycleLocalization.string("距离目标只差最后一点点")
        case .progress100:   return FitCycleLocalization.string("完美达成减脂目标！")
        case .streak3:       return FitCycleLocalization.string("连续三天，好的开始！")
        case .streak7:       return FitCycleLocalization.string("一周连续，好习惯正在形成")
        case .streak14:      return FitCycleLocalization.string("两周坚持，越来越规律了")
        case .streak21:      return FitCycleLocalization.string("科学证明，21天可以养成好习惯")
        case .streak30:      return FitCycleLocalization.string("一个月坚持，自律已成为你的标签")
        case .streak50:      return FitCycleLocalization.string("50天坚持，自律的力量")
        case .streak60:      return FitCycleLocalization.string("60天稳定记录，习惯已经扎根")
        case .streak90:      return FitCycleLocalization.string("90天完整周期，长期改变正在发生")
        case .streak100:     return FitCycleLocalization.string("百日坚持，令人叹服！")
        case .logs10:        return FitCycleLocalization.string("养成记录习惯的第一步")
        case .logs50:        return FitCycleLocalization.string("坚持记录才能看清规律")
        case .logs100:       return FitCycleLocalization.string("100餐记录在册，数据是最好的镜子")
        case .logs200:       return FitCycleLocalization.string("200餐的积累，减脂从未如此有据可查")
        case .logs365:       return FitCycleLocalization.string("365餐！你是真正的记录达人")
        case .logs500:       return FitCycleLocalization.string("500餐记录，日常选择越来越清晰")
        case .logs1000:      return FitCycleLocalization.string("1000餐沉淀，这是一套属于你的饮食地图")
        case .exercise5:     return FitCycleLocalization.string("运动习惯已悄悄养成")
        case .exercise20:    return FitCycleLocalization.string("坚持运动，身体在感谢你")
        case .exercise50:    return FitCycleLocalization.string("50次运动，体能在不断提升")
        case .exercise100:   return FitCycleLocalization.string("100次运动，稳定训练成为生活的一部分")
        case .exercise200:   return FitCycleLocalization.string("200次运动，体能与自律一起升级")
        case .weightLoss1:   return FitCycleLocalization.string("减掉 1 公斤，量变到质变的起点")
        case .weightLoss2:   return FitCycleLocalization.string("减掉 2 公斤，身体正在给出反馈")
        case .weightLoss3:   return FitCycleLocalization.string("减掉 3 公斤，显而易见的改变")
        case .weightLoss5:   return FitCycleLocalization.string("减掉 5 公斤，这就是坚持的力量")
        case .weightLoss7:   return FitCycleLocalization.string("减掉 7 公斤，变化已经很难忽视")
        case .weightLoss10:  return FitCycleLocalization.string("减掉整整 10 公斤，了不起！")
        case .weightLoss15:  return FitCycleLocalization.string("减掉 15 公斤，肉眼可见的蜕变")
        case .weightLoss20:  return FitCycleLocalization.string("减掉 20 公斤，你已经是另一个自己了")
        case .weightLoss30:  return FitCycleLocalization.string("减掉整整 30 公斤，这需要巨大的毅力")
        case .weightLoss40:  return FitCycleLocalization.string("减掉 40 公斤，人生的重大转变")
        case .weightLoss50:  return FitCycleLocalization.string("减掉 50 公斤，这是一个奇迹！")
        case .earlyBreakfast3:  return FitCycleLocalization.string("三天早起记录，健康习惯从早开始")
        case .earlyBreakfast7:  return FitCycleLocalization.string("一周晨间记录，节律越来越稳定")
        case .perfectDay:       return FitCycleLocalization.string("饮食三餐+运动+称重，一天全覆盖")
        case .exerciseVariety3: return FitCycleLocalization.string("尝试了三种以上运动，多样才更健康")
        case .exerciseVariety5: return FitCycleLocalization.string("五种运动体验，训练选择更丰富")
        case .weeklyActive:     return FitCycleLocalization.string("一周三天运动，运动习惯正在成形")
        case .dataFullWeek:     return FitCycleLocalization.string("整整一周不间断记录，了不起的坚持")
        case .dataFullMonth:    return FitCycleLocalization.string("连续一个月有记录，生活方式已经改变")
        case .cycleComplete:    return FitCycleLocalization.string("完成了第一个完整周期，这是真正的突破")
        case .secondCycle:      return FitCycleLocalization.string("开启第二个周期，持续前进才是真正的成长")
        case .thirdCycle:       return FitCycleLocalization.string("第三个周期，长期主义开始兑现")
        }
    }

    var particleCount: Int {
        switch self {
        case .firstLog:                              return 0
        case .firstExercise, .firstWeight:           return 15
        case .activeDay, .allMeals:                  return 20
        case .progress1, .progress3, .progress5, .streak3: return 20
        case .progress10, .streak7, .logs10:         return 25
        case .progress25, .streak14, .logs50:        return 35
        case .progress50, .streak21, .exercise5:     return 50
        case .progress75, .streak30, .logs100:       return 60
        case .progress90, .streak50, .streak60, .exercise20, .logs200: return 65
        case .progress100, .streak90, .streak100, .exercise50: return 100
        case .logs365, .logs500, .exercise100:       return 80
        case .logs1000, .exercise200:                return 110
        case .weightLoss1:                           return 30
        case .weightLoss2, .weightLoss3:             return 45
        case .weightLoss5, .weightLoss7:             return 60
        case .weightLoss10:                          return 80
        case .weightLoss15:                          return 85
        case .weightLoss20:                          return 90
        case .weightLoss30:                          return 95
        case .weightLoss40:                          return 98
        case .weightLoss50:                          return 100
        case .earlyBreakfast3, .earlyBreakfast7:     return 25
        case .perfectDay:                            return 45
        case .exerciseVariety3, .exerciseVariety5:   return 30
        case .weeklyActive:                          return 25
        case .dataFullWeek, .dataFullMonth:          return 35
        case .cycleComplete:                         return 65
        case .secondCycle, .thirdCycle:              return 30
        }
    }

    var bgGradient: LinearGradient {
        let colors: [Color]
        switch self {
        // First-time: warm gold
        case .firstLog, .firstExercise, .firstWeight, .activeDay, .allMeals:
            colors = [Color(red: 0.98, green: 0.76, blue: 0.19),
                      Color(red: 0.95, green: 0.57, blue: 0.12)]
        // Progress green
        case .progress1, .progress3, .progress5, .progress10:
            colors = [Color(red: 0.13, green: 0.72, blue: 0.42),
                      Color(red: 0.09, green: 0.55, blue: 0.54)]
        case .progress25:
            colors = [Color(red: 0.95, green: 0.52, blue: 0.18),
                      Color(red: 0.88, green: 0.36, blue: 0.26)]
        case .progress50, .progress75, .progress90:
            colors = [Color(red: 0.98, green: 0.76, blue: 0.19),
                      Color(red: 0.95, green: 0.52, blue: 0.18)]
        case .progress100:
            colors = [Color(red: 0.98, green: 0.76, blue: 0.19),
                      Color(red: 0.93, green: 0.38, blue: 0.12)]
        // Streaks: orange → red gradient by length
        case .streak3, .streak7:
            colors = [Color(red: 0.98, green: 0.65, blue: 0.18),
                      Color(red: 0.92, green: 0.44, blue: 0.20)]
        case .streak14, .streak21:
            colors = [Color(red: 0.95, green: 0.52, blue: 0.18),
                      Color(red: 0.88, green: 0.28, blue: 0.24)]
        case .streak30, .streak50, .streak60, .streak90, .streak100:
            colors = [Color(red: 0.88, green: 0.18, blue: 0.22),
                      Color(red: 0.72, green: 0.13, blue: 0.38)]
        // Log counts: teal-green
        case .logs10, .logs50:
            colors = [Color(red: 0.13, green: 0.72, blue: 0.42),
                      Color(red: 0.09, green: 0.55, blue: 0.54)]
        case .logs100, .logs200, .logs365, .logs500, .logs1000:
            colors = [Color(red: 0.09, green: 0.60, blue: 0.50),
                      Color(red: 0.05, green: 0.45, blue: 0.60)]
        // Exercise: orange-red
        case .exercise5, .exercise20, .exercise50, .exercise100, .exercise200:
            colors = [Color(red: 0.95, green: 0.52, blue: 0.18),
                      Color(red: 0.88, green: 0.28, blue: 0.24)]
        // Weight loss: purple, deepening with tier
        case .weightLoss1, .weightLoss2, .weightLoss3:
            colors = [Color(red: 0.60, green: 0.30, blue: 0.80),
                      Color(red: 0.45, green: 0.20, blue: 0.70)]
        case .weightLoss5, .weightLoss7, .weightLoss10:
            colors = [Color(red: 0.52, green: 0.18, blue: 0.75),
                      Color(red: 0.38, green: 0.10, blue: 0.65)]
        case .weightLoss15, .weightLoss20:
            colors = [Color(red: 0.44, green: 0.12, blue: 0.72),
                      Color(red: 0.30, green: 0.06, blue: 0.60)]
        case .weightLoss30, .weightLoss40:
            colors = [Color(red: 0.36, green: 0.08, blue: 0.68),
                      Color(red: 0.22, green: 0.04, blue: 0.55)]
        case .weightLoss50:
            colors = [Color(red: 0.30, green: 0.05, blue: 0.65),
                      Color(red: 0.18, green: 0.02, blue: 0.52)]
        // Diet habits: warm sunrise orange
        case .earlyBreakfast3, .earlyBreakfast7:
            colors = [Color(red: 0.98, green: 0.72, blue: 0.18),
                      Color(red: 0.96, green: 0.50, blue: 0.10)]
        case .perfectDay:
            colors = [Color(red: 0.98, green: 0.76, blue: 0.19),
                      Color(red: 0.95, green: 0.52, blue: 0.18)]
        // Exercise: orange-red
        case .exerciseVariety3, .exerciseVariety5, .weeklyActive:
            colors = [Color(red: 0.95, green: 0.52, blue: 0.18),
                      Color(red: 0.88, green: 0.28, blue: 0.24)]
        // Data completeness: teal-green
        case .dataFullWeek, .dataFullMonth:
            colors = [Color(red: 0.13, green: 0.72, blue: 0.42),
                      Color(red: 0.09, green: 0.55, blue: 0.54)]
        // Cycle: deep gold
        case .cycleComplete:
            colors = [Color(red: 0.98, green: 0.76, blue: 0.19),
                      Color(red: 0.88, green: 0.55, blue: 0.10)]
        case .secondCycle, .thirdCycle:
            colors = [Color(red: 0.13, green: 0.72, blue: 0.42),
                      Color(red: 0.09, green: 0.55, blue: 0.54)]
        }
        return LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    var confettiColors: [Color] {
        [.white, Color("MilestoneColor"), Color("IntakeColor"), Color("BurnColor"),
         .cyan, .pink, Color(red: 0.98, green: 0.95, blue: 0.2)]
    }
}

// MARK: - CelebrationView

struct CelebrationView: View {
    let milestoneType: MilestoneType

    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Plan.createdAt, order: .reverse) private var plans: [Plan]
    @Query(sort: \FoodEntry.date) private var allFood: [FoodEntry]
    @Query(sort: \ExerciseEntry.date) private var allExercise: [ExerciseEntry]
    @Query(sort: \WeightEntry.date) private var allWeights: [WeightEntry]

    @State private var appeared = false
    @State private var showReport = false
    @State private var showSupport = false
    @State private var burst = false
    @State private var hapticPulse = 0

    private var celebrationPlan: Plan? {
        plans.first(where: { $0.status == .active }) ?? plans.first
    }

    private var celebrationIntensity: CelebrationIntensity {
        milestoneType.celebrationIntensity
    }

    var body: some View {
        ZStack {
            milestoneType.bgGradient.ignoresSafeArea()

            CelebrationBackgroundRibbons(
                colors: milestoneType.confettiColors,
                active: appeared,
                intensity: celebrationIntensity
            )
            .ignoresSafeArea()
            .allowsHitTesting(false)

            if milestoneType.particleCount > 0 {
                ConfettiLayer(
                    count: milestoneType.particleCount,
                    colors: milestoneType.confettiColors
                )
                .ignoresSafeArea()
                .allowsHitTesting(false)
            }

            VStack(spacing: 28) {
                Spacer()

                CelebrationMedalStage(
                    systemImage: milestoneType.symbolName,
                    colors: milestoneType.confettiColors,
                    active: appeared,
                    burst: burst,
                    intensity: celebrationIntensity,
                    hapticPulse: hapticPulse
                )

                VStack(spacing: 10) {
                    Text(milestoneType.celebrationTitle)
                        .font(.largeTitle.bold())
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)

                    Text(milestoneType.celebrationSubtitle)
                        .font(.title3)
                        .foregroundStyle(.white.opacity(0.88))
                        .multilineTextAlignment(.center)
                }
                .padding(.horizontal, 28)
                .opacity(appeared ? 1 : 0)
                .animation(.easeIn(duration: 0.4).delay(0.2), value: appeared)

                Spacer()

                VStack(spacing: 12) {
                    if milestoneType == .progress100, celebrationPlan != nil {
                        Button {
                            UIImpactFeedbackGenerator(style: .medium).impactOccurred(intensity: 0.72)
                            showReport = true
                        } label: {
                            Text(FitCycleLocalization.string("查看周期总结"))
                                .font(.headline)
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(.white.opacity(0.25))
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                        .buttonStyle(.plain)

                        Button {
                            UIImpactFeedbackGenerator(style: .light).impactOccurred(intensity: 0.55)
                            showSupport = true
                        } label: {
                            Text(FitCycleLocalization.string("支持开发者"))
                                .font(.headline)
                                .foregroundStyle(.white.opacity(0.9))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(.white.opacity(0.20))
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }

                    Button {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred(intensity: 0.42)
                        dismiss()
                    } label: {
                        Text(FitCycleLocalization.string("继续"))
                            .font(.headline)
                            .foregroundStyle(.white.opacity(0.9))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                    }
                }
                .padding(.horizontal, 32)
                .padding(.bottom, 44)
                .opacity(appeared ? 1 : 0)
                .animation(.easeIn(duration: 0.4).delay(0.4), value: appeared)
            }
        }
        .onAppear {
            appeared = true
            runCelebrationHaptics()
            withAnimation(.spring(response: 0.48, dampingFraction: 0.62).delay(0.08)) {
                burst = true
            }
        }
        .sheet(isPresented: $showReport) {
            if let plan = celebrationPlan {
                PlanSummaryReportView(
                    plan: plan,
                    allFood: allFood,
                    allExercise: allExercise,
                    allWeights: allWeights
                )
            }
        }
        .sheet(isPresented: $showSupport) {
            NavigationStack {
                SupportDeveloperView()
            }
        }
    }

    private func runCelebrationHaptics() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        Task { @MainActor in
            let beats = celebrationIntensity.hapticBeats
            for index in beats.indices {
                try? await Task.sleep(for: .milliseconds(beats[index].delayMs))
                UIImpactFeedbackGenerator(style: beats[index].style).impactOccurred(intensity: beats[index].intensity)
                hapticPulse += 1
            }
        }
    }
}

private enum CelebrationIntensity {
    case small
    case medium
    case major

    var ringCount: Int {
        switch self {
        case .small: return 2
        case .medium: return 3
        case .major: return 4
        }
    }

    var sparkleCount: Int {
        switch self {
        case .small: return 18
        case .medium: return 30
        case .major: return 46
        }
    }

    var ribbonCount: Int {
        switch self {
        case .small: return 5
        case .medium: return 8
        case .major: return 12
        }
    }

    var hapticBeats: [(delayMs: Int64, style: UIImpactFeedbackGenerator.FeedbackStyle, intensity: CGFloat)] {
        switch self {
        case .small:
            return [(120, .light, 0.46), (280, .soft, 0.38)]
        case .medium:
            return [(110, .medium, 0.70), (280, .light, 0.54), (460, .soft, 0.42)]
        case .major:
            return [(95, .heavy, 0.88), (250, .medium, 0.72), (430, .light, 0.58), (650, .soft, 0.48)]
        }
    }
}

private extension MilestoneType {
    var celebrationIntensity: CelebrationIntensity {
        switch self {
        case .progress100, .cycleComplete, .streak100, .logs1000, .exercise200,
             .weightLoss20, .weightLoss30, .weightLoss40, .weightLoss50:
            return .major
        case .progress50, .progress75, .progress90, .streak30, .streak50, .streak60,
             .streak90, .logs100, .logs200, .logs365, .logs500, .exercise50, .exercise100,
             .weightLoss5, .weightLoss7, .weightLoss10, .weightLoss15, .dataFullMonth,
             .secondCycle, .thirdCycle:
            return .medium
        default:
            return .small
        }
    }
}

private struct CelebrationMedalStage: View {
    let systemImage: String
    let colors: [Color]
    let active: Bool
    let burst: Bool
    let intensity: CelebrationIntensity
    let hapticPulse: Int

    @State private var pulse = false

    var body: some View {
        ZStack {
            burstLayer
            pulseRings
            medalBase
            highlightArc
            medalSymbol
        }
        .frame(width: 300, height: 300)
        .onChange(of: hapticPulse) { _, newValue in
            guard newValue > 0 else { return }
            pulse = true
            Task {
                try? await Task.sleep(for: .milliseconds(180))
                await MainActor.run {
                    pulse = false
                }
            }
        }
    }

    private var burstLayer: some View {
        CelebrationBurstLayer(
            colors: colors,
            active: burst,
            sparkleCount: intensity.sparkleCount
        )
        .frame(width: 300, height: 300)
        .allowsHitTesting(false)
    }

    private var pulseRings: some View {
        ForEach(0..<intensity.ringCount, id: \.self) { index in
            let opacity = 0.32 - Double(index) * 0.05
            let side = CGFloat(148 + index * 38)
            let scale = active ? CGFloat(1.02 + Double(index) * 0.04) : 0.38
            Circle()
                .stroke(.white.opacity(opacity), lineWidth: CGFloat(1.4 + Double(index)))
                .frame(width: side, height: side)
                .scaleEffect(scale)
                .opacity(active ? 1 : 0)
                .animation(.easeInOut(duration: 1.12 + Double(index) * 0.16).repeatForever(autoreverses: true), value: active)
        }
    }

    private var medalBase: some View {
        Circle()
            .fill(.white.opacity(0.18))
            .frame(width: 154, height: 154)
            .overlay {
                Circle()
                    .stroke(.white.opacity(0.46), lineWidth: 1)
            }
            .shadow(color: .black.opacity(0.22), radius: 18, x: 0, y: 10)
            .shadow(color: .white.opacity(0.24), radius: 28, x: 0, y: 0)
    }

    private var highlightArc: some View {
        Circle()
            .trim(from: 0, to: 0.78)
            .stroke(.white.opacity(0.86), style: StrokeStyle(lineWidth: 4, lineCap: .round))
            .frame(width: 132, height: 132)
            .rotationEffect(.degrees(active ? 335 : -48))
            .opacity(active ? 1 : 0)
            .animation(.smooth(duration: 0.82), value: active)
    }

    private var medalSymbol: some View {
        Image(systemName: systemImage)
            .font(.system(size: 84, weight: .semibold))
            .foregroundStyle(.white)
            .shadow(color: .black.opacity(0.25), radius: 10)
            .symbolEffect(.bounce, value: hapticPulse)
            .scaleEffect(active ? (pulse ? 1.07 : 1.0) : 0.2)
            .animation(.spring(response: 0.5, dampingFraction: 0.58), value: active)
            .animation(.spring(response: 0.26, dampingFraction: 0.55), value: pulse)
    }
}

private struct CelebrationBurstLayer: View {
    let colors: [Color]
    let active: Bool
    let sparkleCount: Int

    var body: some View {
        TimelineView(.animation) { timeline in
            Canvas { context, size in
                draw(context: context, size: size, time: timeline.date.timeIntervalSinceReferenceDate)
            }
        }
    }

    private func draw(context: GraphicsContext, size: CGSize, time: TimeInterval) {
        guard active else { return }
        let center = CGPoint(x: size.width / 2, y: size.height / 2)
        let safeColors = colors.isEmpty ? [Color.white] : colors
        for index in 0..<sparkleCount {
            let base = Double(index) / Double(max(sparkleCount, 1)) * .pi * 2
            let spin = time * (0.22 + Double(index % 6) * 0.018)
            let orbit = CGFloat(72 + (index % 9) * 12)
            let pulse = CGFloat(sin(time * 2.0 + Double(index)) * 10)
            let x = center.x + cos(base + spin) * (orbit + pulse)
            let y = center.y + sin(base + spin) * (orbit + pulse)
            let side = CGFloat(2 + index % 5)
            let rect = CGRect(x: x, y: y, width: side, height: side)
            let color = safeColors[index % safeColors.count]
            context.fill(Path(ellipseIn: rect), with: .color(color.opacity(0.74)))
        }

        for index in 0..<20 {
            let angle = Double(index) / 20.0 * .pi * 2 + time * 0.12
            let left = CGPoint(x: center.x + cos(angle - 0.025) * size.width * 0.46,
                               y: center.y + sin(angle - 0.025) * size.height * 0.46)
            let right = CGPoint(x: center.x + cos(angle + 0.025) * size.width * 0.46,
                                y: center.y + sin(angle + 0.025) * size.height * 0.46)
            var path = Path()
            path.move(to: center)
            path.addLine(to: left)
            path.addLine(to: right)
            path.closeSubpath()
            context.fill(path, with: .color(Color.white.opacity(0.035)))
        }
    }
}

private struct CelebrationBackgroundRibbons: View {
    let colors: [Color]
    let active: Bool
    let intensity: CelebrationIntensity

    var body: some View {
        TimelineView(.animation) { timeline in
            Canvas { context, size in
                draw(context: context, size: size, time: timeline.date.timeIntervalSinceReferenceDate)
            }
        }
    }

    private func draw(context: GraphicsContext, size: CGSize, time: TimeInterval) {
        guard active else { return }
        let safeColors = colors.isEmpty ? [Color.white] : colors
        for index in 0..<intensity.ribbonCount {
            let progress = (time * (0.035 + Double(index) * 0.004) + Double(index) * 0.13)
                .truncatingRemainder(dividingBy: 1.4)
            let y = size.height * CGFloat(progress - 0.22)
            let startX = size.width * CGFloat(0.05 + Double(index % 4) * 0.12)
            let end = CGPoint(x: size.width - startX * 0.35, y: y + CGFloat(120 + index * 9))
            var path = Path()
            path.move(to: CGPoint(x: startX, y: y))
            path.addCurve(
                to: end,
                control1: CGPoint(x: size.width * 0.30, y: y - 90),
                control2: CGPoint(x: size.width * 0.66, y: y + 180)
            )
            let color = safeColors[index % safeColors.count]
            context.stroke(
                path,
                with: .color(color.opacity(0.075)),
                style: StrokeStyle(lineWidth: CGFloat(1.4 + Double(index % 4)), lineCap: .round)
            )
        }
    }
}

// MARK: - Confetti particle system

private struct ConfettiParticle {
    let startX, startY: CGFloat
    let fallSpeed: CGFloat
    let rotSpeed: Double
    let swayFreq: Double
    let swayAmp: CGFloat
    let width, height: CGFloat
    let color: Color
    let lifetime: Double
    let birthDelay: Double
    let startTime: Double
}

private struct ConfettiLayer: View {
    let count: Int
    let colors: [Color]

    @State private var particles: [ConfettiParticle] = []

    var body: some View {
        TimelineView(.animation) { timeline in
            Canvas { ctx, size in
                let now = timeline.date.timeIntervalSinceReferenceDate
                for p in particles {
                    draw(p, at: now, in: ctx, size: size)
                }
            }
        }
        .onAppear {
            let now = Date().timeIntervalSinceReferenceDate
            particles = (0..<count).map { _ in
                ConfettiParticle(
                    startX:     CGFloat.random(in: 0.02...0.98),
                    startY:     CGFloat.random(in: -0.45...0.0),
                    fallSpeed:  CGFloat.random(in: 130...290),
                    rotSpeed:   Double.random(in: 90...320) * (Bool.random() ? 1 : -1),
                    swayFreq:   Double.random(in: 0.5...1.6),
                    swayAmp:    CGFloat.random(in: 10...28),
                    width:      CGFloat.random(in: 6...15),
                    height:     CGFloat.random(in: 3...9),
                    color:      colors.randomElement()!,
                    lifetime:   Double.random(in: 2.8...5.2),
                    birthDelay: Double.random(in: 0...1.4),
                    startTime:  now
                )
            }
        }
    }

    private func draw(_ p: ConfettiParticle, at now: Double, in ctx: GraphicsContext, size: CGSize) {
        let elapsed = now - p.startTime - p.birthDelay
        guard elapsed > 0 else { return }

        let y = p.startY * size.height + CGFloat(elapsed) * p.fallSpeed
        guard y < size.height + 40 else { return }

        let x = p.startX * size.width + sin(elapsed * p.swayFreq * .pi * 2) * p.swayAmp
        let angle = elapsed * p.rotSpeed * .pi / 180
        let progress = elapsed / p.lifetime
        let opacity = progress > 0.72 ? max(0.0, 1.0 - (progress - 0.72) / 0.28) : 1.0
        guard opacity > 0 else { return }

        let hw = p.width / 2, hh = p.height / 2
        let cosA = CGFloat(cos(angle)), sinA = CGFloat(sin(angle))
        let corners: [(CGFloat, CGFloat)] = [(-hw, -hh), (hw, -hh), (hw, hh), (-hw, hh)]

        var path = Path()
        let pts = corners.map { (dx, dy) in
            CGPoint(x: x + dx * cosA - dy * sinA,
                    y: y + dx * sinA + dy * cosA)
        }
        path.move(to: pts[0])
        for pt in pts.dropFirst() { path.addLine(to: pt) }
        path.closeSubpath()

        ctx.fill(path, with: .color(p.color.opacity(opacity)))
    }
}
