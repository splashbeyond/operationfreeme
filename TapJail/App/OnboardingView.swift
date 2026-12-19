import Charts
import SwiftUI
import UserNotifications

private struct OnboardingSource: Identifiable {
    let id = UUID()
    let title: String
    let detail: String
    let url: URL
}

struct OnboardingView: View {
    @Binding var route: AppRoute
    @EnvironmentObject private var jail: JailController
    @EnvironmentObject private var purchases: PurchaseManager

    @State private var step = 0

    // Quiz (multi-select)
    @State private var selectedGoals: Set<String> = []
    @State private var selectedPains: Set<String> = []

    // Screen time slider
    @State private var screenTimeHours: Double = 3

    // Demo circle (step 2)
    @State private var demoTapCount = 0

    // Analyzing (step 9)
    @State private var analysisProgress: Double = 0

    // Life dots (step 13)
    @State private var dotsRevealed = 0

    // Commitment circle (step 19)
    @State private var commitTapCount = 0
    @State private var committed = false

    // Time savings animation (step 15)
    @State private var tsDotRevealCount = 0

    // Notifications screen (step 21)
    @State private var notifCardsVisible = false

    // Sources
    @State private var showSources = false

    // Time worth (step 9)
    @State private var hourlyRateIndex = TimeWorthCalculator.defaultSliderIndex
    @State private var revealedCost: Double = 0

    // Time savings flip (step 16)
    @State private var tsOthersDimmed = false
    @State private var tsFlippedCount = 0
    @State private var tsShowMoney = false

    // Auth error
    @State private var showAuthError = false

    private let totalSteps = 24

    private let sleepYears = 27
    private let workYears = 13
    private let onboardingSources: [OnboardingSource] = [
        OnboardingSource(
            title: "Task Switching",
            detail: "The American Psychological Association summarizes research on switching costs and lost productive time.",
            url: URL(string: "https://www.apa.org/research/action/multitask")!
        ),
        OnboardingSource(
            title: "Phone Notifications",
            detail: "Pielot, Church, and de Oliveira measured real-world mobile notifications and found a median of 63.5 notifications per day.",
            url: URL(string: "https://pielot.org/pubs/Pielot2014-MobileHCI-Notifications-InfoBites.pdf")!
        ),
        OnboardingSource(
            title: "Bedtime Screens",
            detail: "Hjetland and colleagues found screen use in bed was associated with higher insomnia odds and shorter sleep duration.",
            url: URL(string: "https://www.frontiersin.org/journals/psychiatry/articles/10.3389/fpsyt.2025.1548273/full")!
        ),
        OnboardingSource(
            title: "Screen Time and Mental Health",
            detail: "A National Survey of Children's Health analysis linked 4+ hours of screen time with higher odds of depression and anxiety.",
            url: URL(string: "https://pubmed.ncbi.nlm.nih.gov/33721600/")!
        )
    ]

    private var isAuthorized: Bool {
        switch jail.authorizationStatus {
        case .approved, .approvedWithDataAccess:
            return true
        default:
            return false
        }
    }

    // MARK: - Derived

    private var yearsLost: Int {
        max(1, Int(screenTimeHours * 80.0 / 16.0))
    }

    private var yearsRecovered: Int {
        max(1, yearsLost / 2)
    }

    private var profileName: String {
        switch screenTimeHours {
        case ..<2:   return "The Casual Checker"
        case ..<4:   return "The Habitual Scroller"
        case ..<6:   return "The Daily Drainer"
        case ..<8:   return "The Deep Scroller"
        default:     return "The All-Day Addict"
        }
    }

    private var profileDescription: String {
        switch screenTimeHours {
        case ..<2:
            return "You check your phone often but keep sessions short. TapJail helps you make those checks intentional."
        case ..<4:
            return "You're in the average range — but averages still add up to years of your life. TapJail makes every session a choice."
        case ..<6:
            return "Your phone is taking a significant portion of your day. Most of that time probably wasn't planned."
        case ..<8:
            return "Your screen time is eating into sleep, work, and relationships. TapJail puts friction between you and the habit."
        default:
            return "Your phone is your default state. That is the problem TapJail is built to solve."
        }
    }

    // MARK: - Navigation

    private func advance() {
        withAnimation(.easeInOut(duration: 0.32)) { step += 1 }
    }

    private var pageTransition: AnyTransition {
        .asymmetric(
            insertion: .move(edge: .trailing).combined(with: .opacity),
            removal: .move(edge: .leading).combined(with: .opacity)
        )
    }

    // MARK: - Body

    var body: some View {
        ZStack(alignment: .top) {
            TapJailColor.black.ignoresSafeArea()

            if step < totalSteps {
                progressBar
            }

            ZStack {
                switch step {
                case 0:  welcomeScreen
                case 1:  mechanicScreen
                case 2:  demoScreen
                case 3:  escalationScreen
                case 4:  notYourFaultScreen
                case 5:  personalizeScreen
                case 6:  goalScreen
                case 7:  painScreen
                case 8:  screenTimeScreen
                case 9:  timeWorthScreen
                case 10: analyzingScreen
                case 11: profileScreen
                case 12: oofScreen
                case 13: yearsLostScreen
                case 14: lifeDotsScreen
                case 15: goodNewsScreen
                case 16: timeSavingsScreen
                case 17: whyItWorksScreen
                case 18: researchScreen
                case 19: commitmentScreen
                case 20: permissionScreen
                case 21: notificationsScreen
                case 22: beforeAfterScreen
                case 23: costRevealScreen
                default: paywallScreen
                }
            }
            .id(step)
            .transition(pageTransition)
        }
        .sheet(isPresented: $showSources) {
            sourcesSheet
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
    }

    // MARK: - Progress Bar

    private var progressBar: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(TapJailColor.white.opacity(0.1))
                Capsule()
                    .fill(TapJailColor.red)
                    .frame(width: geo.size.width * (Double(min(step, totalSteps - 1)) / Double(totalSteps - 1)))
                    .animation(.easeInOut(duration: 0.3), value: step)
            }
            .frame(height: 3)
        }
        .frame(height: 3)
        .padding(.horizontal, 24)
        .padding(.top, 56)
    }

    // MARK: - Step 0: Welcome

    private var welcomeScreen: some View {
        VStack(spacing: 0) {
            Spacer()

            Image("TapJailIcon")
                .resizable()
                .scaledToFit()
                .frame(width: 120, height: 120)
                .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))

            Spacer().frame(height: 32)

            Text("TapJail")
                .font(.tapJail(52, weight: .bold))
                .foregroundStyle(TapJailColor.white)

            Spacer().frame(height: 16)

            Text("Your phone is winning.\nTapJail fixes that.")
                .font(.tapJail(20))
                .foregroundStyle(TapJailColor.muted)
                .multilineTextAlignment(.center)
                .lineSpacing(4)

            Spacer()

            primaryButton("Lock In") { advance() }
                .padding(.horizontal, 24)

            Spacer().frame(height: 50)
        }
    }

    // MARK: - Step 1: The Mechanic

    private var mechanicScreen: some View {
        scrollScreen {
            Spacer().frame(height: 24)

            Text("How it works.")
                .font(.tapJail(32, weight: .bold))
                .foregroundStyle(TapJailColor.white)

            Spacer().frame(height: 32)

            VStack(spacing: 12) {
                mechanicRow(number: "1", icon: "square.grid.2x2.fill", text: "Pick the apps that waste your time.")
                mechanicRow(number: "2", icon: "lock.fill", text: "Start the lock.")
                mechanicRow(number: "3", icon: "shield.fill", text: "Open a blocked app — TapJail stops you.")
                mechanicRow(number: "4", icon: "hand.tap.fill", text: "Tap 100 times to break out.")
            }

            Spacer().frame(height: 12)

            Text("No bypass. No grace period. No shortcuts.")
                .font(.tapJail(14))
                .foregroundStyle(TapJailColor.muted)
                .multilineTextAlignment(.center)

            Spacer()

            primaryButton("Got it") { advance() }
        }
    }

    private func mechanicRow(number: String, icon: String, text: String) -> some View {
        HStack(alignment: .center, spacing: 16) {
            ZStack {
                Circle()
                    .fill(TapJailColor.red)
                    .frame(width: 40, height: 40)
                Image(systemName: icon)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(TapJailColor.white)
            }
            Text(text)
                .font(.tapJail(16))
                .foregroundStyle(TapJailColor.white)
                .fixedSize(horizontal: false, vertical: true)
            Spacer()
        }
        .padding(16)
        .background(TapJailColor.surface)
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(TapJailColor.divider, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    // MARK: - Step 2: Interactive Demo

    private var demoScreen: some View {
        VStack(spacing: 0) {
            Spacer()

            VStack(spacing: 8) {
                Text("Try it.")
                    .font(.tapJail(32, weight: .bold))
                    .foregroundStyle(TapJailColor.white)
                Text("Tap the circle.")
                    .font(.tapJail(17))
                    .foregroundStyle(TapJailColor.muted)
            }

            Spacer().frame(height: 32)

            Text("\(demoTapCount)")
                .font(.tapJail(80, weight: .bold))
                .foregroundStyle(TapJailColor.white)
                .contentTransition(.numericText())
                .frame(height: 88)

            Text("/ 5 taps")
                .font(.tapJail(15))
                .foregroundStyle(TapJailColor.muted)

            Spacer().frame(height: 32)

            Button {
                guard demoTapCount < 5 else { return }
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                withAnimation(.easeInOut(duration: 0.06)) {
                    demoTapCount += 1
                }
            } label: {
                Circle()
                    .fill(TapJailColor.red)
                    .frame(width: 240, height: 240)
            }
            .buttonStyle(TapCircleButtonStyle())
            .disabled(demoTapCount >= 5)
            .opacity(demoTapCount >= 5 ? 0.5 : 1)
            .animation(.easeInOut(duration: 0.2), value: demoTapCount >= 5)

            Spacer().frame(height: 32)

            if demoTapCount >= 5 {
                primaryButton("That's the mechanic.") { advance() }
                    .padding(.horizontal, 24)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            } else {
                Color.clear.frame(height: 56)
            }

            Spacer().frame(height: 50)
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.72), value: demoTapCount)
    }

    // MARK: - Step 3: Escalation Chart

    private var escalationScreen: some View {
        VStack(spacing: 0) {
            Spacer().frame(height: 80)

            // Header — same size, left-aligned
            VStack(alignment: .leading, spacing: 8) {
                Text("It gets harder\nevery time.")
                    .font(.tapJail(32, weight: .bold))
                    .foregroundStyle(TapJailColor.white)

                Text("Every 15 minutes past your budget, the next breakout doubles.")
                    .font(.tapJail(15, weight: .light))
                    .foregroundStyle(TapJailColor.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 24)

            Spacer()

            // Bar chart — compact, no fixed height so it breathes
            Chart(escalationStages) { stage in
                BarMark(
                    x: .value("Stage", stage.label),
                    y: .value("Taps", stage.taps)
                )
                .foregroundStyle(TapJailColor.red)
                .cornerRadius(4)
                .annotation(position: .top, alignment: .center, spacing: 4) {
                    Text(stage.taps >= 1000 ? "1k" : "\(stage.taps)")
                        .font(.tapJail(10, weight: .bold))
                        .foregroundStyle(TapJailColor.white)
                }
            }
            .chartYAxis(.hidden)
            .chartXAxis {
                AxisMarks { _ in
                    AxisValueLabel()
                        .font(.tapJail(9))
                        .foregroundStyle(TapJailColor.muted)
                }
            }
            .frame(height: 150)
            .padding(.horizontal, 24)

            Spacer()

            // Stage breakdown rows — tighter padding
            VStack(spacing: 0) {
                escalationRow(time: "Budget hit", taps: 100,  isFirst: true)
                Divider().overlay(TapJailColor.divider)
                escalationRow(time: "+15 min",   taps: 200,  isFirst: false)
                Divider().overlay(TapJailColor.divider)
                escalationRow(time: "+30 min",   taps: 400,  isFirst: false)
                Divider().overlay(TapJailColor.divider)
                escalationRow(time: "+45 min",   taps: 800,  isFirst: false)
                Divider().overlay(TapJailColor.divider)
                escalationRow(time: "+60 min",   taps: 1000, isFirst: false)
                Divider().overlay(TapJailColor.divider)
                escalationRow(time: "+75 min+",  taps: 1000, isFirst: false)
            }
            .background(TapJailColor.surface)
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(TapJailColor.divider, lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .padding(.horizontal, 24)

            Spacer()

            Text("The pain is the point.")
                .font(.tapJail(13))
                .foregroundStyle(TapJailColor.muted)

            Spacer()

            primaryButton("Understood") { advance() }
                .padding(.horizontal, 24)

            Spacer().frame(height: 50)
        }
    }

    private var escalationStages: [EscalationStage] {
        [
            EscalationStage(label: "Budget\nhit", taps: 100),
            EscalationStage(label: "+15\nmin",    taps: 200),
            EscalationStage(label: "+30\nmin",    taps: 400),
            EscalationStage(label: "+45\nmin",    taps: 800),
            EscalationStage(label: "+60\nmin",    taps: 1000),
            EscalationStage(label: "+75\nmin+",   taps: 1000),
        ]
    }

    private func escalationRow(time: String, taps: Int, isFirst: Bool) -> some View {
        HStack {
            Text(time)
                .font(.tapJail(14, weight: isFirst ? .bold : .regular))
                .foregroundStyle(isFirst ? TapJailColor.red : TapJailColor.muted)
                .frame(width: 90, alignment: .leading)

            Spacer()

            HStack(spacing: 4) {
                Text(taps >= 1000 ? "1,000" : "\(taps)")
                    .font(.tapJail(16, weight: .bold))
                    .foregroundStyle(TapJailColor.white)
                    .monospacedDigit()
                Text("taps")
                    .font(.tapJail(13))
                    .foregroundStyle(TapJailColor.muted)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 9)
    }

    // MARK: - Step 4: Not Your Fault (was 3)

    private var notYourFaultScreen: some View {
        scrollScreen {
            Spacer().frame(height: 16)

            VStack(alignment: .leading, spacing: 4) {
                Text("You're not addicted.")
                    .font(.tapJail(28, weight: .bold))
                    .foregroundStyle(TapJailColor.white)
                Text("Your time is being taken.")
                    .font(.tapJail(28, weight: .bold))
                    .foregroundStyle(TapJailColor.red)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Spacer().frame(height: 28)

            VStack(spacing: 12) {
                infoCard(icon: "iphone", text: "Apps are designed to keep you opening them. You're fighting billion-dollar algorithms.")
                infoCard(icon: "bell.badge.fill", text: "Variable rewards — likes, new posts, notifications — hijack the same brain loops as gambling.")
                infoCard(icon: "hand.tap.fill", text: "TapJail doesn't fight willpower. It makes opening the app cost you something real.")
            }

            Spacer()

            primaryButton("Good to know") { advance() }
        }
    }

    private func infoCard(icon: String, text: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(TapJailColor.red)
                .frame(width: 32, height: 32)
                .background(TapJailColor.red.opacity(0.12))
                .clipShape(Circle())
            Text(text)
                .font(.tapJail(15))
                .foregroundStyle(TapJailColor.white)
                .fixedSize(horizontal: false, vertical: true)
            Spacer()
        }
        .padding(16)
        .background(TapJailColor.surface)
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(TapJailColor.divider, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    // MARK: - Step 4: Personalize

    private var personalizeScreen: some View {
        VStack(spacing: 0) {
            Spacer()

            Image("TapJailIcon")
                .resizable()
                .scaledToFit()
                .frame(width: 80, height: 80)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                .onAppear {
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.65)) { }
                }

            Spacer().frame(height: 28)

            Text("Let's set up TapJail for you.")
                .font(.tapJail(28, weight: .bold))
                .foregroundStyle(TapJailColor.white)
                .multilineTextAlignment(.center)

            Spacer().frame(height: 12)

            Text("Your answers shape how TapJail locks in.")
                .font(.tapJail(16))
                .foregroundStyle(TapJailColor.muted)
                .multilineTextAlignment(.center)

            Spacer()

            primaryButton("Let's do it") { advance() }
                .padding(.horizontal, 24)

            Spacer().frame(height: 50)
        }
    }

    // MARK: - Step 5: Goal Quiz

    private let goals = [
        "Get more focused",
        "Stop mindless scrolling",
        "Sleep better",
        "Be more productive",
        "Spend less time on my phone",
        "Just trying it out",
    ]

    private var goalScreen: some View {
        quizScreen(
            question: "What are your goals?",
            options: goals,
            selected: $selectedGoals
        ) { advance() }
    }

    // MARK: - Step 6: Pain Quiz

    private let pains = [
        "Loss of focus",
        "Anxiety or overstimulation",
        "Bad sleep",
        "Productivity drops",
        "I feel mentally drained",
        "Less time with people I care about",
    ]

    private var painScreen: some View {
        quizScreen(
            question: "How does your phone affect you most?",
            options: pains,
            selected: $selectedPains
        ) { advance() }
    }

    private func quizScreen(
        question: String,
        options: [String],
        selected: Binding<Set<String>>,
        onContinue: @escaping () -> Void
    ) -> some View {
        scrollScreen {
            Spacer().frame(height: 16)

            Text(question)
                .font(.tapJail(26, weight: .bold))
                .foregroundStyle(TapJailColor.white)
                .frame(maxWidth: .infinity, alignment: .leading)

            Text("Select all that apply.")
                .font(.tapJail(14))
                .foregroundStyle(TapJailColor.muted)
                .frame(maxWidth: .infinity, alignment: .leading)

            Spacer().frame(height: 24)

            VStack(spacing: 10) {
                ForEach(options, id: \.self) { option in
                    let isSelected = selected.wrappedValue.contains(option)
                    Button {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        withAnimation(.spring(response: 0.22, dampingFraction: 0.65)) {
                            if isSelected {
                                selected.wrappedValue.remove(option)
                            } else {
                                selected.wrappedValue.insert(option)
                            }
                        }
                    } label: {
                        HStack {
                            Text(option)
                                .font(.tapJail(16))
                                .foregroundStyle(TapJailColor.white)
                            Spacer()
                            if isSelected {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundStyle(TapJailColor.red)
                            }
                        }
                        .padding(.horizontal, 16)
                        .frame(height: 56)
                        .background(isSelected ? TapJailColor.red.opacity(0.12) : TapJailColor.surface)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .stroke(
                                    isSelected ? TapJailColor.red : TapJailColor.divider,
                                    lineWidth: isSelected ? 1.5 : 1
                                )
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .scaleEffect(isSelected ? 1.01 : 1)
                    }
                    .buttonStyle(.plain)
                }
            }

            Spacer()

            primaryButton("Continue", disabled: selected.wrappedValue.isEmpty) { onContinue() }
        }
    }

    // MARK: - Step 7: Screen Time Slider

    private var screenTimeScreen: some View {
        scrollScreen {
            Spacer().frame(height: 16)

            Text("How long are you on your phone each day?")
                .font(.tapJail(26, weight: .bold))
                .foregroundStyle(TapJailColor.white)
                .frame(maxWidth: .infinity, alignment: .leading)

            Text("You can tell the truth.")
                .font(.tapJail(14))
                .foregroundStyle(TapJailColor.muted)
                .frame(maxWidth: .infinity, alignment: .leading)

            Spacer().frame(height: 32)

            Text("\(Int(screenTimeHours)) hrs")
                .font(.tapJail(56, weight: .bold))
                .foregroundStyle(TapJailColor.red)
                .contentTransition(.numericText())
                .animation(.easeInOut(duration: 0.1), value: Int(screenTimeHours))

            Spacer().frame(height: 20)

            Slider(value: $screenTimeHours, in: 1...12, step: 0.5)
                .tint(TapJailColor.red)
                .padding(.horizontal, 4)
                .onChange(of: screenTimeHours) { _, _ in
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                }

            HStack {
                Text("1h").font(.tapJail(12)).foregroundStyle(TapJailColor.muted)
                Spacer()
                Text("12h+").font(.tapJail(12)).foregroundStyle(TapJailColor.muted)
            }

            Spacer().frame(height: 12)

            Text(screenTimeLabel)
                .font(.tapJail(14))
                .foregroundStyle(TapJailColor.red)
                .frame(maxWidth: .infinity, alignment: .leading)
                .animation(.easeInOut(duration: 0.15), value: screenTimeLabel)

            Spacer()

            primaryButton("Continue") { advance() }
        }
    }

    private var screenTimeLabel: String {
        switch screenTimeHours {
        case ..<2:   return "Below average."
        case ..<4:   return "The average person's range."
        case ..<6:   return "That's a significant chunk of your day."
        case ..<8:   return "That's a significant percentage of your life."
        case ..<10:  return "More than a part-time job."
        default:     return "Almost your entire waking life."
        }
    }

    // MARK: - Time Worth (after the screen-time slider)

    private var hourlyRate: Double {
        TimeWorthCalculator.sliderValue(at: hourlyRateIndex)
    }

    private var yearlyTimeCost: Double? {
        TimeWorthCalculator.yearlyCost(dailyHours: screenTimeHours, hourlyRate: hourlyRate)
    }

    private var localCurrencyCode: String {
        Locale.current.currency?.identifier ?? "USD"
    }

    private func wholeCurrency(_ value: Double) -> String {
        value.formatted(.currency(code: localCurrencyCode).precision(.fractionLength(0)))
    }

    private var hourlyRateText: String {
        let amount = wholeCurrency(hourlyRate)
        return TimeWorthCalculator.isTopOfRange(index: hourlyRateIndex) ? "\(amount)+" : amount
    }

    private var dailyHoursText: String {
        screenTimeHours.formatted(.number.precision(.fractionLength(0...1)))
    }

    private var hourlyRateSlider: Binding<Double> {
        Binding(
            get: { Double(hourlyRateIndex) },
            set: { hourlyRateIndex = Int($0.rounded()) }
        )
    }

    private var timeWorthScreen: some View {
        scrollScreen {
            Spacer().frame(height: 16)

            Text("How much is an hour of your time worth?")
                .font(.tapJail(26, weight: .bold))
                .foregroundStyle(TapJailColor.white)
                .frame(maxWidth: .infinity, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)

            Text("What you earn, or what you would pay to get an hour back.")
                .font(.tapJail(14))
                .foregroundStyle(TapJailColor.muted)
                .frame(maxWidth: .infinity, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 6)

            Spacer().frame(height: 32)

            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(hourlyRateText)
                    .font(.tapJail(56, weight: .bold))
                    .foregroundStyle(TapJailColor.red)
                    .contentTransition(.numericText())
                    .animation(.easeInOut(duration: 0.1), value: hourlyRateIndex)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)

                Text("/ hour")
                    .font(.tapJail(18, weight: .bold))
                    .foregroundStyle(TapJailColor.muted)
            }
            .accessibilityElement(children: .combine)

            Spacer().frame(height: 20)

            Slider(
                value: hourlyRateSlider,
                in: 0...Double(TimeWorthCalculator.sliderValues.count - 1),
                step: 1
            )
            .tint(TapJailColor.red)
            .padding(.horizontal, 4)
            .accessibilityLabel("Hourly value")
            .accessibilityValue(hourlyRateText)
            .onChange(of: hourlyRateIndex) { _, _ in
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
            }

            HStack {
                Text(wholeCurrency(TimeWorthCalculator.sliderValues.first ?? 1))
                    .font(.tapJail(12)).foregroundStyle(TapJailColor.muted)
                Spacer()
                Text("\(wholeCurrency(TimeWorthCalculator.sliderValues.last ?? 1000))+")
                    .font(.tapJail(12)).foregroundStyle(TapJailColor.muted)
            }

            if let yearlyTimeCost {
                Spacer().frame(height: 28)

                VStack(alignment: .leading, spacing: 8) {
                    Text("At \(dailyHoursText) h/day, your phone time is worth about")
                        .font(.tapJail(15))
                        .foregroundStyle(TapJailColor.white)
                        .fixedSize(horizontal: false, vertical: true)

                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text(wholeCurrency(yearlyTimeCost))
                            .font(.tapJail(34, weight: .bold))
                            .foregroundStyle(TapJailColor.white)
                            .contentTransition(.numericText())
                            .animation(.easeInOut(duration: 0.1), value: hourlyRateIndex)
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)

                        Text("a year")
                            .font(.tapJail(18, weight: .bold))
                            .foregroundStyle(TapJailColor.muted)
                    }

                    Text("Based on the hours and hourly value you entered.")
                        .font(.tapJail(12))
                        .foregroundStyle(TapJailColor.muted)
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(TapJailColor.surface)
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(TapJailColor.divider, lineWidth: 1)
                )
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .accessibilityElement(children: .combine)
            }

            Spacer().frame(height: 28)

            primaryButton("Continue") {
                TimeWorthStore.save(dailyHours: screenTimeHours, hourlyRate: hourlyRate)
                advance()
            }
        }
    }

    // MARK: - Step 8: Analyzing

    private var analyzingScreen: some View {
        VStack {
            Spacer()

            VStack(spacing: 24) {
                Image("TapJailIcon")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 64, height: 64)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

                VStack(spacing: 10) {
                    Text("Analyzing your habits...")
                        .font(.tapJail(16))
                        .foregroundStyle(TapJailColor.muted)

                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(TapJailColor.white.opacity(0.1))
                            Capsule()
                                .fill(TapJailColor.red)
                                .frame(width: geo.size.width * analysisProgress)
                                .animation(.easeInOut(duration: 2.5), value: analysisProgress)
                        }
                        .frame(height: 3)
                    }
                    .frame(height: 3)
                    .padding(.horizontal, 24)
                }
            }

            Spacer()
        }
        .task {
            analysisProgress = 1.0
            try? await Task.sleep(nanoseconds: 2_700_000_000)
            advance()
        }
    }

    // MARK: - Step 9: Profile Reveal

    private var screenTimeScore: Int {
        switch screenTimeHours {
        case ..<2:   return 88
        case ..<3:   return 74
        case ..<4:   return 61
        case ..<5:   return 50
        case ..<6:   return 40
        case ..<8:   return 29
        case ..<10:  return 18
        default:     return 9
        }
    }

    private var screenTimeScoreReason: String {
        switch screenTimeScore {
        case 75...:
            return "Better than most — but this still adds up to ~\(yearsLost) years of your life."
        case 55...:
            return "In the average range. That's ~\(yearsLost) years projected for a screen."
        case 35...:
            return "Your phone is consuming a significant chunk of your waking life."
        case 20...:
            return "This is affecting your focus, sleep, and mental clarity."
        default:
            return "Your phone is your dominant daily activity. This is the exact problem TapJail fixes."
        }
    }

    private var profileScreen: some View {
        scrollScreen {
            Spacer().frame(height: 24)

            Text("Your profile is")
                .font(.tapJail(16))
                .foregroundStyle(TapJailColor.muted)
                .frame(maxWidth: .infinity, alignment: .leading)

            Text(profileName)
                .font(.tapJail(32, weight: .bold))
                .foregroundStyle(TapJailColor.white)
                .frame(maxWidth: .infinity, alignment: .leading)

            Spacer().frame(height: 20)

            Text(profileDescription)
                .font(.tapJail(16))
                .foregroundStyle(TapJailColor.muted)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)

            Spacer().frame(height: 24)

            VStack(alignment: .leading, spacing: 12) {
                Text("Screen Time Score")
                    .font(.tapJail(13))
                    .foregroundStyle(TapJailColor.muted)

                HStack(alignment: .lastTextBaseline, spacing: 4) {
                    Text("\(screenTimeScore)")
                        .font(.tapJail(64, weight: .bold))
                        .foregroundStyle(TapJailColor.red)
                    Text("/100")
                        .font(.tapJail(24))
                        .foregroundStyle(TapJailColor.muted)
                }

                Text(screenTimeScoreReason)
                    .font(.tapJail(14))
                    .foregroundStyle(TapJailColor.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(20)
            .background(TapJailColor.surface)
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(TapJailColor.red.opacity(0.35), lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

            Spacer()

            primaryButton("Makes sense") { advance() }
        }
    }

    // MARK: - Step 10: OOF

    private var oofScreen: some View {
        ZStack {
            TapJailColor.black.ignoresSafeArea()

            VStack {
                Spacer()
                Text("OOF")
                    .font(.tapJail(96, weight: .bold))
                    .foregroundStyle(TapJailColor.white)
                Spacer().frame(height: 16)
                Text("I have some bad news for you...")
                    .font(.tapJail(18))
                    .foregroundStyle(TapJailColor.muted)
                Spacer()
                Button("Skip") { advance() }
                    .font(.tapJail(15))
                    .foregroundStyle(TapJailColor.muted)
                Spacer().frame(height: 48)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture { advance() }
        .onAppear {
            UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
        }
    }

    // MARK: - Step 11: Years Lost

    private var yearsLostScreen: some View {
        VStack(spacing: 0) {
            Spacer()

            Text("You're on track to spend")
                .font(.tapJail(18))
                .foregroundStyle(TapJailColor.muted)

            Spacer().frame(height: 12)

            Text("~\(yearsLost) years")
                .font(.tapJail(72, weight: .bold))
                .foregroundStyle(TapJailColor.red)

            Spacer().frame(height: 8)

            Text("of your life on this phone")
                .font(.tapJail(18))
                .foregroundStyle(TapJailColor.muted)

            Spacer().frame(height: 20)

            Text("Projection based on your answers and an 80-year life.")
                .font(.tapJail(12))
                .foregroundStyle(TapJailColor.muted.opacity(0.6))

            Spacer()

            primaryButton("Next") { advance() }
                .padding(.horizontal, 24)

            Spacer().frame(height: 50)
        }
        .multilineTextAlignment(.center)
        .onAppear {
            UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
        }
    }

    // MARK: - Step 12: Life Dots

    private var freeYears: Int {
        max(0, 80 - sleepYears - workYears - yearsLost)
    }

    private var lifeDotsScreen: some View {
        VStack(spacing: 0) {
            Spacer()

            Text("Your life,\nbroken down.")
                .font(.tapJail(26, weight: .bold))
                .foregroundStyle(TapJailColor.white)
                .multilineTextAlignment(.center)

            Spacer().frame(height: 28)

            LifeDotsGrid(yearsLost: yearsLost, sleepYears: sleepYears, workYears: workYears, revealed: dotsRevealed)

            Spacer().frame(height: 20)

            VStack(spacing: 8) {
                HStack(spacing: 20) {
                    legendDot(color: TapJailColor.raised, label: "\(freeYears) yrs free time")
                    legendDot(color: TapJailColor.red, label: "~\(yearsLost) yrs screen time")
                }
                HStack(spacing: 20) {
                    legendDot(color: TapJailColor.blue, label: "\(sleepYears) yrs asleep")
                    legendDot(color: TapJailColor.green, label: "\(workYears) yrs working")
                }
            }

            Text("Based on an 80-year life.")
                .font(.tapJail(11))
                .foregroundStyle(TapJailColor.muted.opacity(0.55))
                .padding(.top, 10)

            Spacer()

            primaryButton("Next") { advance() }
                .padding(.horizontal, 24)

            Spacer().frame(height: 50)
        }
        .task {
            for i in 0...80 {
                try? await Task.sleep(nanoseconds: 20_000_000)
                dotsRevealed = i
            }
        }
        .onAppear {
            UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
        }
    }

    private func legendDot(color: Color, label: String) -> some View {
        HStack(spacing: 6) {
            Circle().fill(color).frame(width: 10, height: 10)
            Text(label).font(.tapJail(12)).foregroundStyle(TapJailColor.muted)
        }
    }

    // MARK: - Step 13: Good News

    private var goodNewsScreen: some View {
        VStack(spacing: 0) {
            Spacer()

            Image("TapJailIcon")
                .resizable()
                .scaledToFit()
                .frame(width: 80, height: 80)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))

            Spacer().frame(height: 28)

            Text("The good news is...")
                .font(.tapJail(18))
                .foregroundStyle(TapJailColor.muted)

            Spacer().frame(height: 8)

            Text("TapJail could help you reclaim")
                .font(.tapJail(22, weight: .bold))
                .foregroundStyle(TapJailColor.white)

            Text("~\(yearsRecovered) years")
                .font(.tapJail(64, weight: .bold))
                .foregroundStyle(TapJailColor.green)

            Text("back.")
                .font(.tapJail(22, weight: .bold))
                .foregroundStyle(TapJailColor.white)

            Spacer()

            primaryButton("Let's do this") { advance() }
                .padding(.horizontal, 24)

            Spacer().frame(height: 50)
        }
        .multilineTextAlignment(.center)
        .onAppear {
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        }
    }

    // MARK: - Step 14: Time Savings

    private var reducedYearsLost: Int {
        max(0, yearsLost - yearsRecovered)
    }

    private var hoursBackPerDay: Double {
        screenTimeHours / 2
    }

    private var yearlyValueBack: Double? {
        TimeWorthCalculator.yearlyCost(dailyHours: hoursBackPerDay, hourlyRate: hourlyRate)
    }

    private var timeSavingsScreen: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 92)

            Text("Here's what TapJail\ncould give back.")
                .font(.tapJail(26, weight: .bold))
                .foregroundStyle(TapJailColor.white)
                .multilineTextAlignment(.center)

            Spacer().frame(height: 28)

            LifeDotsGrid(
                yearsLost: yearsLost,
                sleepYears: sleepYears,
                workYears: workYears,
                revealed: tsDotRevealCount,
                dimNonPhone: tsOthersDimmed,
                flippedCount: tsFlippedCount,
                dotSize: 20,
                spacing: 7
            )

            Spacer().frame(height: 20)

            HStack(spacing: 20) {
                legendDot(color: TapJailColor.red, label: "~\(yearsLost - tsFlippedCount) yrs on your phone")
                legendDot(color: TapJailColor.green, label: "~\(tsFlippedCount) yrs back")
            }
            .contentTransition(.numericText())
            .opacity(tsOthersDimmed ? 1 : 0)

            Text("Based on an 80-year life and cutting your screen time in half.")
                .font(.tapJail(11))
                .foregroundStyle(TapJailColor.muted.opacity(0.55))
                .multilineTextAlignment(.center)
                .padding(.top, 10)
                .padding(.horizontal, 24)

            Spacer().frame(height: 28)

            VStack(spacing: 6) {
                Text("~\(tsFlippedCount) years")
                    .font(.tapJail(48, weight: .bold))
                    .foregroundStyle(TapJailColor.green)
                    .contentTransition(.numericText())

                Text("back in your life.")
                    .font(.tapJail(18))
                    .foregroundStyle(TapJailColor.muted)

                if tsShowMoney, let yearlyValueBack {
                    Text("That's \(hoursBackPerDay.formatted(.number.precision(.fractionLength(0...1)))) hours a day, worth about \(wholeCurrency(yearlyValueBack)) a year at your rate.")
                        .font(.tapJail(15, weight: .bold))
                        .foregroundStyle(TapJailColor.white)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, 10)
                        .padding(.horizontal, 24)
                        .transition(.opacity.combined(with: .move(edge: .bottom)))
                }
            }
            .multilineTextAlignment(.center)
            .opacity(tsOthersDimmed ? 1 : 0)
            .frame(minHeight: 140, alignment: .top)

            Spacer(minLength: 16)

            primaryButton("Continue") { advance() }
                .padding(.horizontal, 24)

            Spacer().frame(height: 50)
        }
        .task { await runTimeSavingsAnimation() }
        .onAppear {
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        }
    }

    /// Reveal the life grid, fade everything but phone time, then flip the saved years
    /// from red to green one at a time with a tick, and finally show what that time is worth.
    private func runTimeSavingsAnimation() async {
        // Each sleep throws when the user leaves the screen, which ends the sequence there.
        do {
            for i in 0...80 {
                try await Task.sleep(for: .milliseconds(16))
                tsDotRevealCount = i
            }

            try await Task.sleep(for: .milliseconds(450))
            withAnimation(.easeInOut(duration: 0.45)) { tsOthersDimmed = true }
            try await Task.sleep(for: .milliseconds(600))

            let toFlip = yearsRecovered
            let interval = min(0.16, 2.2 / Double(max(toFlip, 1)))
            let tick = UIImpactFeedbackGenerator(style: .light)
            for _ in 0..<toFlip {
                withAnimation(.spring(response: 0.28, dampingFraction: 0.55)) { tsFlippedCount += 1 }
                tick.impactOccurred()
                try await Task.sleep(for: .seconds(interval))
            }

            UINotificationFeedbackGenerator().notificationOccurred(.success)
            try await Task.sleep(for: .milliseconds(300))
            withAnimation(.easeOut(duration: 0.35)) { tsShowMoney = true }
        } catch {
            return
        }
    }

    // MARK: - Step 15: Why It Works

    private var whyItWorksScreen: some View {
        scrollScreen {
            Spacer().frame(height: 16)

            Text("Why TapJail works.")
                .font(.tapJail(28, weight: .bold))
                .foregroundStyle(TapJailColor.white)
                .frame(maxWidth: .infinity, alignment: .leading)

            Spacer().frame(height: 28)

            VStack(spacing: 10) {
                comparisonCard(icon: "xmark", label: "App blockers → You bypass them and feel worse.", positive: false)
                comparisonCard(icon: "xmark", label: "Timers → Easy to ignore. No real cost.", positive: false)
                comparisonCard(icon: "checkmark", label: "TapJail → Opens the app costs 100 taps. A real, physical price.", positive: true)
            }

            Spacer().frame(height: 16)

            Text("Most people decide the app isn't worth 100 taps. That's the whole idea.")
                .font(.tapJail(14))
                .foregroundStyle(TapJailColor.muted)
                .multilineTextAlignment(.center)

            Spacer()

            primaryButton("Continue") { advance() }
        }
    }

    private func comparisonCard(icon: String, label: String, positive: Bool) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(positive ? TapJailColor.green : TapJailColor.red)
                .frame(width: 28, height: 28)
                .background(positive ? TapJailColor.green.opacity(0.12) : TapJailColor.red.opacity(0.12))
                .clipShape(Circle())

            Text(label)
                .font(.tapJail(15))
                .foregroundStyle(TapJailColor.white)
                .fixedSize(horizontal: false, vertical: true)

            Spacer()
        }
        .padding(16)
        .background(TapJailColor.surface)
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(positive ? TapJailColor.green.opacity(0.3) : TapJailColor.divider, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    // MARK: - Step 16: Research

    private var researchScreen: some View {
        scrollScreen {
            Spacer().frame(height: 16)

            Text("What your phone\nis doing to you.")
                .font(.tapJail(28, weight: .bold))
                .foregroundStyle(TapJailColor.white)
                .frame(maxWidth: .infinity, alignment: .leading)

            Text("Backed by research.")
                .font(.tapJail(14))
                .foregroundStyle(TapJailColor.muted)
                .frame(maxWidth: .infinity, alignment: .leading)

            Spacer().frame(height: 24)

            VStack(spacing: 12) {
                researchCard(
                    icon: "brain.head.profile",
                    stat: "63.5/day",
                    detail: "median mobile notifications recorded per participant in a small one-week in-situ study."
                )
                researchCard(
                    icon: "chart.line.downtrend.xyaxis",
                    stat: "Up to 40%",
                    detail: "productive time can be lost to task switching, according to APA's summary of multitasking research."
                )
                researchCard(
                    icon: "moon.zzz",
                    stat: "~24 min",
                    detail: "less sleep per extra hour of screen use in bed in a large university-student study."
                )
                researchCard(
                    icon: "heart.slash",
                    stat: "2.23× odds",
                    detail: "of depression among adolescents reporting 4+ hours of daily screen time in one national survey analysis."
                )
            }

            Button {
                showSources = true
            } label: {
                Label("Sources", systemImage: "link")
                    .font(.tapJail(14, weight: .bold))
                    .foregroundStyle(TapJailColor.muted)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
            }
            .buttonStyle(.plain)
            .accessibilityHint("Shows the research sources behind these claims.")

            Spacer()

            primaryButton("Continue") { advance() }
        }
    }

    private func researchCard(icon: String, stat: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(TapJailColor.red)
                .frame(width: 40, height: 40)
                .background(TapJailColor.red.opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

            VStack(alignment: .leading, spacing: 4) {
                Text(stat)
                    .font(.tapJail(18, weight: .bold))
                    .foregroundStyle(TapJailColor.white)
                Text(detail)
                    .font(.tapJail(13))
                    .foregroundStyle(TapJailColor.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer()
        }
        .padding(16)
        .background(TapJailColor.surface)
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(TapJailColor.divider, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    // MARK: - Step 18: Commitment Tap

    private var commitmentScreen: some View {
        VStack(spacing: 0) {
            Spacer()

            VStack(spacing: 8) {
                Text("Ready to lock in?")
                    .font(.tapJail(28, weight: .bold))
                    .foregroundStyle(TapJailColor.white)
                Text("Tap the circle 5 times to commit.")
                    .font(.tapJail(16))
                    .foregroundStyle(TapJailColor.muted)
            }
            .frame(maxWidth: .infinity)
            .multilineTextAlignment(.center)

            Spacer().frame(height: 32)

            Text("\(commitTapCount)/5")
                .font(.tapJail(22, weight: .bold))
                .foregroundStyle(committed ? TapJailColor.green : TapJailColor.white)
                .contentTransition(.numericText())
                .frame(maxWidth: .infinity)
                .multilineTextAlignment(.center)

            Spacer().frame(height: 24)

            Button {
                guard commitTapCount < 5 else { return }
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                withAnimation(.spring(response: 0.2, dampingFraction: 0.5)) {
                    commitTapCount += 1
                    if commitTapCount == 5 {
                        committed = true
                        UINotificationFeedbackGenerator().notificationOccurred(.success)
                    }
                }
            } label: {
                Circle()
                    .fill(committed ? TapJailColor.green : TapJailColor.red)
                    .frame(width: 240, height: 240)
                    .overlay(
                        committed
                            ? AnyView(Image(systemName: "checkmark")
                                .font(.system(size: 56, weight: .bold))
                                .foregroundStyle(TapJailColor.white))
                            : AnyView(EmptyView())
                    )
            }
            .buttonStyle(TapCircleButtonStyle())
            .animation(.easeInOut(duration: 0.3), value: committed)

            Spacer().frame(height: 32)

            if committed {
                primaryButton("I'm locked in") { advance() }
                    .padding(.horizontal, 24)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            } else {
                Color.clear.frame(height: 56)
            }

            Spacer().frame(height: 50)
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.7), value: committed)
    }

    // MARK: - Step 19: Screen Time Permission

    private var permissionScreen: some View {
        VStack(spacing: 0) {
            Spacer()

            HStack(spacing: 20) {
                Image("TapJailIcon")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 64, height: 64)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                Image(systemName: "hourglass")
                    .font(.system(size: 48, weight: .light))
                    .foregroundStyle(TapJailColor.white)
            }

            Spacer().frame(height: 32)

            Text("Connect TapJail to Screen Time")
                .font(.tapJail(26, weight: .bold))
                .foregroundStyle(TapJailColor.white)
                .multilineTextAlignment(.center)

            Spacer().frame(height: 12)

            Text("Your data is completely private and never leaves your device.")
                .font(.tapJail(15))
                .foregroundStyle(TapJailColor.muted)
                .multilineTextAlignment(.center)

            Spacer().frame(height: 8)

            Text("TapJail needs this permission to block apps.")
                .font(.tapJail(14))
                .foregroundStyle(TapJailColor.muted.opacity(0.7))
                .multilineTextAlignment(.center)

            Spacer()

            VStack(spacing: 12) {
                primaryButton("Connect Screen Time") {
                    Task {
                        await jail.requestAuthorization()
                        if isAuthorized {
                            showAuthError = false
                            advance()
                        } else {
                            showAuthError = true
                        }
                    }
                }

                if showAuthError {
                    Text("Screen Time access is needed to block apps. Please try again.")
                        .font(.tapJail(13))
                        .foregroundStyle(TapJailColor.red)
                        .multilineTextAlignment(.center)
                }
            }
            .padding(.horizontal, 24)

            Spacer().frame(height: 50)
        }
        .padding(.horizontal, 24)
    }

    // MARK: - Step 20: Notifications

    private var notificationsScreen: some View {
        VStack(spacing: 0) {
            Spacer()

            // Header
            VStack(spacing: 8) {
                Image(systemName: "bell.badge.fill")
                    .font(.system(size: 36))
                    .foregroundStyle(TapJailColor.red)

                Text("Don't miss a win.")
                    .font(.tapJail(28, weight: .bold))
                    .foregroundStyle(TapJailColor.white)

                Text("Here's what TapJail will send you:")
                    .font(.tapJail(15))
                    .foregroundStyle(TapJailColor.muted)
            }
            .multilineTextAlignment(.center)
            .padding(.horizontal, 24)

            Spacer().frame(height: 28)

            // Real notification previews
            VStack(spacing: 10) {
                mockNotifCard(
                    title: "Tap to enter TapJail",
                    body: "Tap 100 times to break out of TapJail."
                )
                .offset(y: notifCardsVisible ? 0 : -16)
                .opacity(notifCardsVisible ? 1 : 0)
                .animation(.spring(response: 0.45, dampingFraction: 0.72).delay(0.05), value: notifCardsVisible)

                mockNotifCard(
                    title: "Unlocked until midnight",
                    body: "Your daily budget and tap count reset at midnight."
                )
                .offset(y: notifCardsVisible ? 0 : -16)
                .opacity(notifCardsVisible ? 1 : 0)
                .animation(.spring(response: 0.45, dampingFraction: 0.72).delay(0.18), value: notifCardsVisible)
            }
            .padding(.horizontal, 24)

            Spacer()

            // CTA
            VStack(spacing: 12) {
                primaryButton("Allow Notifications") {
                    UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound]) { _, _ in
                        DispatchQueue.main.async { advance() }
                    }
                }

                Button("Not now") { advance() }
                    .font(.tapJail(15))
                    .foregroundStyle(TapJailColor.muted)
            }
            .padding(.horizontal, 24)

            Spacer().frame(height: 50)
        }
        .onAppear {
            withAnimation { notifCardsVisible = true }
        }
    }

    @ViewBuilder
    private func mockNotifCard(title: String, body: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image("TapJailIcon")
                .resizable()
                .scaledToFit()
                .frame(width: 42, height: 42)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

            VStack(alignment: .leading, spacing: 3) {
                HStack(alignment: .center) {
                    Text("TAPJAIL")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text("now")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                    Image(systemName: "chevron.down")
                        .font(.system(size: 9, weight: .medium))
                        .foregroundStyle(.secondary)
                }

                Text(title)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.primary)

                Text(body)
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(16)
        .background(.thinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        )
    }

    // MARK: - Step 21: Before / After

    private var beforeAfterScreen: some View {
        scrollScreen {
            Spacer().frame(height: 16)

            Text("Here's what could change.")
                .font(.tapJail(28, weight: .bold))
                .foregroundStyle(TapJailColor.white)
                .frame(maxWidth: .infinity, alignment: .leading)

            Spacer().frame(height: 28)

            HStack(spacing: 16) {
                screenTimeChartCard(
                    label: "BEFORE",
                    subtitle: "\(Int(screenTimeHours))h / day",
                    data: beforeDailyData,
                    accentColor: TapJailColor.red
                )
                screenTimeChartCard(
                    label: "WITH TAPJAIL",
                    subtitle: "~\(afterHoursLabel) / day",
                    data: afterDailyData,
                    accentColor: TapJailColor.green
                )
            }

            Text("Illustrative projection based on your answers. Results are not guaranteed.")
                .font(.tapJail(11))
                .foregroundStyle(TapJailColor.muted.opacity(0.6))
                .fixedSize(horizontal: false, vertical: true)

            Spacer().frame(height: 28)

            VStack(spacing: 10) {
                featureRow(icon: "lock.fill", text: "Blocks the apps that steal your time.")
                featureRow(icon: "arrow.counterclockwise", text: "Resets every night. Fresh start every day.")
                featureRow(icon: "hand.tap.fill", text: "100 taps to break out. Most of the time you won't bother.")
            }

            Spacer()

            primaryButton("I want my time back") { advance() }
        }
    }

    private let dayVariation: [Double] = [0.88, 1.0, 0.82, 1.08, 0.94, 1.16, 1.06]
    private let dayLabels = ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]

    private var beforeDailyData: [DailyHours] {
        zip(0..., zip(dayLabels, dayVariation)).map { i, pair in
            DailyHours(id: i, day: pair.0, hours: min(12, screenTimeHours * pair.1))
        }
    }

    private var afterHoursValue: Double { max(0.5, screenTimeHours * 0.22) }

    private var afterHoursLabel: String {
        afterHoursValue < 1 ? "30 min" : "\(Int(afterHoursValue))h"
    }

    private var afterDailyData: [DailyHours] {
        zip(0..., zip(dayLabels, dayVariation)).map { i, pair in
            DailyHours(id: i, day: pair.0, hours: min(afterHoursValue * 1.4, afterHoursValue * pair.1))
        }
    }

    private func screenTimeChartCard(
        label: String,
        subtitle: String,
        data: [DailyHours],
        accentColor: Color
    ) -> some View {
        let yMax = max(screenTimeHours * 1.2, 2)
        return VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(.tapJail(10, weight: .bold))
                .foregroundStyle(accentColor)
                .tracking(1.5)

            Text(subtitle)
                .font(.tapJail(20, weight: .bold))
                .foregroundStyle(accentColor)

            Chart {
                ForEach(data) { item in
                    BarMark(
                        x: .value("Day", item.day),
                        y: .value("Hours", item.hours)
                    )
                    .foregroundStyle(accentColor)
                    .cornerRadius(4)
                }
            }
            .chartYScale(domain: 0...yMax)
            .chartYAxis(.hidden)
            .chartXAxis {
                AxisMarks(values: .automatic) { _ in
                    AxisValueLabel()
                        .foregroundStyle(TapJailColor.muted)
                }
            }
            .chartPlotStyle { plot in
                plot.background(Color.clear)
            }
            .frame(height: 100)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(TapJailColor.surface)
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(accentColor.opacity(0.35), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private func featureRow(icon: String, text: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 15))
                .foregroundStyle(TapJailColor.green)
                .frame(width: 28, height: 28)
                .background(TapJailColor.green.opacity(0.1))
                .clipShape(Circle())

            Text(text)
                .font(.tapJail(15))
                .foregroundStyle(TapJailColor.white)
                .fixedSize(horizontal: false, vertical: true)

            Spacer()
        }
        .padding(14)
        .background(TapJailColor.surface)
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(TapJailColor.divider, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    // MARK: - Cost Reveal (right before the paywall)

    private var costRevealScreen: some View {
        VStack(spacing: 0) {
            Spacer()

            Text("THE REAL PRICE OF YOUR PHONE")
                .font(.tapJail(12, weight: .bold))
                .foregroundStyle(TapJailColor.muted)
                .tracking(1.2)

            Spacer().frame(height: 18)

            Text("Your phone costs you")
                .font(.tapJail(22, weight: .bold))
                .foregroundStyle(TapJailColor.white)

            Text(wholeCurrency(revealedCost))
                .font(.tapJail(64, weight: .bold))
                .foregroundStyle(TapJailColor.red)
                .contentTransition(.numericText(value: revealedCost))
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .padding(.horizontal, 24)

            Text("a year.")
                .font(.tapJail(22, weight: .bold))
                .foregroundStyle(TapJailColor.white)

            Spacer().frame(height: 24)

            if let yearlyTimeCost {
                VStack(spacing: 6) {
                    Text("\(dailyHoursText) h/day × 365 days × \(hourlyRateText)/hour")
                        .font(.tapJail(14))
                        .foregroundStyle(TapJailColor.muted)

                    Text("About \(wholeCurrency(yearlyTimeCost / 12)) every month.")
                        .font(.tapJail(14))
                        .foregroundStyle(TapJailColor.muted)
                }
                .padding(.horizontal, 24)
            }

            Spacer()

            primaryButton("Take it back") { advance() }
                .padding(.horizontal, 24)

            Spacer().frame(height: 50)
        }
        .multilineTextAlignment(.center)
        .task {
            revealedCost = 0
            try? await Task.sleep(for: .milliseconds(350))
            withAnimation(.easeOut(duration: 1.1)) {
                revealedCost = yearlyTimeCost ?? 0
            }
            UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
        }
    }

    // MARK: - Step 22 (default): Paywall

    private var paywallScreen: some View {
        TapJailPaywallView(onEntitlementUnlocked: finishOnboardingIfEntitled)
    }

    private func finishOnboardingIfEntitled() {
        guard purchases.isPro else {
            return
        }

        jail.completeOnboarding()
        withAnimation { route = .lock }
    }

    private var sourcesSheet: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Research can show associations and averages, not guarantee individual outcomes.")
                        .font(.tapJail(14))
                        .foregroundStyle(TapJailColor.muted)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.bottom, 4)

                    ForEach(onboardingSources) { source in
                        Link(destination: source.url) {
                            HStack(alignment: .top, spacing: 12) {
                                Image(systemName: "arrow.up.right.square")
                                    .font(.system(size: 16, weight: .semibold))
                                    .foregroundStyle(TapJailColor.green)
                                    .frame(width: 28, height: 28)

                                VStack(alignment: .leading, spacing: 5) {
                                    Text(source.title)
                                        .font(.tapJail(16, weight: .bold))
                                        .foregroundStyle(TapJailColor.white)

                                    Text(source.detail)
                                        .font(.tapJail(13))
                                        .foregroundStyle(TapJailColor.muted)
                                        .fixedSize(horizontal: false, vertical: true)
                                }

                                Spacer(minLength: 0)
                            }
                            .padding(16)
                            .background(TapJailColor.surface)
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .stroke(TapJailColor.divider, lineWidth: 1)
                            )
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(20)
            }
            .background(TapJailColor.black)
            .navigationTitle("Sources")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private func badgeLabel(_ text: String) -> some View {
        Text(text)
            .font(.tapJail(12, weight: .bold))
            .foregroundStyle(TapJailColor.white)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(TapJailColor.surface)
            .overlay(
                Capsule().stroke(TapJailColor.divider, lineWidth: 1)
            )
            .clipShape(Capsule())
    }

    private func planCard(title: String, price: String, detail: String, highlighted: Bool) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.tapJail(17, weight: .bold))
                    .foregroundStyle(TapJailColor.white)
                if !detail.isEmpty {
                    Text(detail)
                        .font(.tapJail(12))
                        .foregroundStyle(TapJailColor.muted)
                }
            }
            Spacer()
            Text(price)
                .font(.tapJail(17, weight: .bold))
                .foregroundStyle(highlighted ? TapJailColor.green : TapJailColor.muted)
        }
        .padding(18)
        .background(highlighted ? TapJailColor.green.opacity(0.06) : TapJailColor.surface)
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(highlighted ? TapJailColor.green : TapJailColor.divider, lineWidth: highlighted ? 1.5 : 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    // MARK: - Shared Helpers

    private func scrollScreen<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Spacer().frame(height: 80)
                content()
                Spacer().frame(height: 50)
            }
            .padding(.horizontal, 24)
        }
    }

    private func primaryButton(
        _ title: String,
        disabled: Bool = false,
        action: @escaping () -> Void
    ) -> some View {
        Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            action()
        } label: {
            Text(title)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(OnboardingPrimaryButtonStyle(disabled: disabled))
        .disabled(disabled)
    }
}

// MARK: - Onboarding Button Style

struct OnboardingPrimaryButtonStyle: ButtonStyle {
    var disabled: Bool = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.tapJail(17, weight: .bold))
            .foregroundStyle(disabled ? TapJailColor.muted : TapJailColor.black)
            .padding(.vertical, 16)
            .background(
                disabled
                    ? TapJailColor.raised
                    : TapJailColor.green.opacity(configuration.isPressed ? 0.78 : 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.easeInOut(duration: 0.08), value: configuration.isPressed)
    }
}

// MARK: - Life Dots Grid

struct LifeDotsGrid: View {
    let yearsLost: Int
    let sleepYears: Int
    let workYears: Int
    let revealed: Int
    /// Fades every dot that is not phone time, so the phone years stand alone.
    var dimNonPhone: Bool = false
    /// Phone-time dots, counted from the start of the phone zone, that have flipped to "time back".
    var flippedCount: Int = 0
    var dotSize: CGFloat = 14
    var spacing: CGFloat = 6

    private let totalDots = 80
    private let columns = 10

    var body: some View {
        let phoneStart = totalDots - yearsLost
        let workStart = phoneStart - workYears
        let sleepStart = workStart - sleepYears

        LazyVGrid(
            columns: Array(repeating: GridItem(.fixed(dotSize), spacing: spacing), count: columns),
            spacing: spacing
        ) {
            ForEach(0..<totalDots, id: \.self) { index in
                let isRevealed = index < revealed
                let isPhone = index >= phoneStart
                let isFlipped = isPhone && index < phoneStart + flippedCount
                let color: Color = {
                    if isFlipped { return TapJailColor.green }
                    if isPhone { return TapJailColor.red }
                    if index >= workStart  { return TapJailColor.green }
                    if index >= sleepStart { return TapJailColor.blue }
                    return TapJailColor.raised
                }()

                Circle()
                    .fill(isRevealed ? color : Color.clear)
                    .frame(width: dotSize, height: dotSize)
                    .opacity(dimNonPhone && !isPhone ? 0.15 : 1)
                    .scaleEffect(isFlipped ? 1.18 : 1)
                    .animation(.easeOut(duration: 0.04).delay(Double(index) * 0.015), value: revealed)
                    .animation(.easeInOut(duration: 0.35).delay(Double(totalDots - 1 - index) * 0.02), value: yearsLost)
                    .animation(.easeInOut(duration: 0.45), value: dimNonPhone)
                    .animation(.spring(response: 0.28, dampingFraction: 0.55), value: isFlipped)
            }
        }
        .accessibilityElement()
        .accessibilityLabel("80 dots, one per year of life. \(yearsLost) are screen time, \(flippedCount) of those turned into time back.")
    }
}

struct DailyHours: Identifiable {
    let id: Int
    let day: String
    let hours: Double
}

struct EscalationStage: Identifiable {
    let id = UUID()
    let label: String
    let taps: Int
}
