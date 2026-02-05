import SwiftUI

struct SettingsView: View {
    @ObservedObject var user = HemlineUser.shared
    @Environment(\.presentationMode) var presentationMode
    
    @State private var initialSex: UserSex = .female
    @State private var initialHairType: HairType = .wavy
    @State private var initialAge: Int = 25
    @State private var initialNotificationFrequency: NotificationFrequency = .threeHours
    @State private var initialNotificationStartTime: Double = 28800
    
    var body: some View {
        NavigationView {
            ZStack {
                // Consistent Background
                LinearGradient(
                    colors: [Color.orange.opacity(0.3), Color.blue.opacity(0.3)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 20) {
                        // Combined Settings Section
                        VStack(spacing: 0) {
                            // Identity
                            CompactSettingRow(title: "Identity", selection: $user.sex)
                            Divider()
                            
                            // Age
                            HStack {
                                Text("Age")
                                    .font(.body)
                                    .foregroundColor(.primary)
                                
                                Spacer()
                                
                                Stepper("", value: $user.age, in: 13...100)
                                    .labelsHidden()
                                
                                Text("\(user.age)")
                                    .foregroundColor(.secondary)
                                    .frame(minWidth: 30)
                                    .padding(.vertical, 5)
                                    .padding(.horizontal, 10)
                                    .background(Color.black.opacity(0.05))
                                    .cornerRadius(8)
                            }
                            .padding()
                            Divider()
                            
                            // Hair Struggle
                            CompactSettingRow(title: "Hair Struggle", selection: $user.hairType)
                            Divider()
                            
                            // Frequency
                            CompactSettingRow(title: "Frequency", selection: $user.notificationFrequency)
                            Divider()
                            
                            // First Alert
                            HStack {
                                Text("First Alert")
                                    .font(.body)
                                    .foregroundColor(.primary)
                                Spacer()
                                DatePicker("", selection: Binding(
                                    get: {
                                        let date = Calendar.current.startOfDay(for: Date())
                                        return date.addingTimeInterval(user.notificationStartTime)
                                    },
                                    set: { newDate in
                                        let components = Calendar.current.dateComponents([.hour, .minute], from: newDate)
                                        let seconds = (Double(components.hour ?? 0) * 3600) + (Double(components.minute ?? 0) * 60)
                                        user.notificationStartTime = seconds
                                    }
                                ), displayedComponents: .hourAndMinute)
                                .labelsHidden()
                            }
                            .padding()
                            
                            Divider()
                            
                            // Temperature Unit
                            CompactSettingRow(title: "Temperature", selection: $user.unit)
                        }
                        .background(.ultraThinMaterial)
                        .cornerRadius(15)
                        .padding(.horizontal)
                        
                        // About Section
                        VStack(spacing: 0) {
                            Link(destination: URL(string: "https://komorebiessentials.github.io/Hemline_Terms/privacy.html")!) {
                                HStack {
                                    Text("Privacy Policy")
                                        .foregroundColor(.primary)
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                                .padding()
                            }
                            Divider()
                            Link(destination: URL(string: "https://komorebiessentials.github.io/Hemline_Terms/terms.html")!) {
                                HStack {
                                    Text("Terms of Service")
                                        .foregroundColor(.primary)
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                                .padding()
                            }
                            Divider()
                            HStack {
                                Text("Version")
                                Spacer()
                                Text(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0")
                                    .foregroundColor(.secondary)
                            }
                            .padding()
                        }
                        .background(.ultraThinMaterial)
                        .cornerRadius(15)
                        .padding(.horizontal)
                        

                    }
                    .padding(.vertical)
                    
                    // Removed Debug / Test Section (Inside ScrollView)
                }
            }
            .navigationTitle("Settings")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        // Request Permission if frequency is not .never
                        if user.notificationFrequency != .never {
                            NotificationManager.shared.requestPermission()
                        }
                        
                        // Check if notification settings changed - need to reschedule
                        let notificationSettingsChanged = user.notificationFrequency != initialNotificationFrequency || 
                                                          user.notificationStartTime != initialNotificationStartTime
                        
                        // Check if advice-related settings changed
                        let adviceSettingsChanged = user.sex != initialSex || 
                                                    user.hairType != initialHairType || 
                                                    user.age != initialAge
                        
                        if adviceSettingsChanged {
                            // Need new AI advice
                            Task { await HemlineBrain.shared.refreshData(forceAdvice: true) }
                        } else if notificationSettingsChanged {
                            // Only need to reschedule notifications (triggers analyzeAndSchedule)
                            Task { await HemlineBrain.shared.refreshData(forceRefresh: true) }
                        }
                        
                        presentationMode.wrappedValue.dismiss()
                    }
                    .foregroundColor(.primary)
                }
            }
            .onAppear {
                initialSex = user.sex
                initialHairType = user.hairType
                initialAge = user.age
                initialNotificationFrequency = user.notificationFrequency
                initialNotificationStartTime = user.notificationStartTime
            }
        }
    }
}

struct CompactSettingRow<T: Hashable & RawRepresentable & CaseIterable>: View where T.RawValue == String {
    let title: String
    @Binding var selection: T
    
    var body: some View {
        HStack {
            Text(title)
                .font(.body)
                .foregroundColor(.primary)
            
            Spacer()
            
            Menu {
                ForEach(Array(T.allCases), id: \.self) { option in
                    Button(action: {
                        selection = option
                    }) {
                        HStack {
                            Text(option.rawValue)
                            if option == selection {
                                Image(systemName: "checkmark")
                            }
                        }
                    }
                }
            } label: {
                HStack(spacing: 5) {
                    Text(selection.rawValue)
                        .foregroundColor(.secondary)
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .padding(.vertical, 5)
                .padding(.horizontal, 10)
                .background(Color.black.opacity(0.05))
                .cornerRadius(8)
            }
        }
        .padding()
    }
}

struct SettingsView_Previews: PreviewProvider {
    static var previews: some View {
        SettingsView()
    }
}
