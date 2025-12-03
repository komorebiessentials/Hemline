import SwiftUI

struct SettingsView: View {
    @ObservedObject var user = HemlineUser.shared
    @Environment(\.presentationMode) var presentationMode
    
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
                
                Form {
                    // Section 1: My Style
                    Section(header: Text("My Style")) {
                        Picker("Identity", selection: $user.sex) {
                            ForEach(UserSex.allCases, id: \.self) { sex in
                                Text(sex.rawValue).tag(sex)
                            }
                        }
                        
                        Picker("Hair Struggle", selection: $user.hairType) {
                            ForEach(HairType.allCases, id: \.self) { type in
                                Text(type.rawValue).tag(type)
                            }
                        }
                    }
                    .listRowBackground(Color.white.opacity(0.5))
                    
                    // Section 2: Notifications
                    Section(header: Text("Notifications")) {
                        Picker("Frequency", selection: $user.notificationFrequency) {
                            ForEach(NotificationFrequency.allCases, id: \.self) { freq in
                                Text(freq.rawValue).tag(freq)
                            }
                        }
                        
                        DatePicker("First Alert", selection: Binding(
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
                    }
                    .listRowBackground(Color.white.opacity(0.5))
                    
                    // Section 3: Preferences
                    Section(header: Text("Preferences")) {
                        Picker("Temperature Unit", selection: $user.unit) {
                            ForEach(TemperatureUnit.allCases, id: \.self) { unit in
                                Text(unit.rawValue).tag(unit)
                            }
                        }
                        .pickerStyle(.segmented)
                    }
                    .listRowBackground(Color.white.opacity(0.5))
                    
                    // Section 3: About
                    Section(header: Text("About")) {
                        Link("Privacy Policy", destination: URL(string: "https://www.hemlineapp.com/privacy")!)
                        Link("Terms of Service", destination: URL(string: "https://www.hemlineapp.com/terms")!)
                        
                        HStack {
                            Text("Version")
                            Spacer()
                            Text(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0")
                                .foregroundColor(.secondary)
                        }
                    }
                    .listRowBackground(Color.white.opacity(0.5))
                    
                    // Section 4: Reset (Dev only, maybe?)
                    Section {
                        Button("Reset Onboarding (Dev)") {
                            presentationMode.wrappedValue.dismiss()
                            user.hasCompletedOnboarding = false
                        }
                        .foregroundColor(.red)
                    }
                    .listRowBackground(Color.white.opacity(0.5))
                }
                .scrollContentBackground(.hidden)
            }
            .navigationTitle("Settings")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        presentationMode.wrappedValue.dismiss()
                    }
                    .foregroundColor(.primary)
                }
            }
            .toolbarBackground(.hidden, for: .navigationBar)
        }
    }
}

struct SettingsView_Previews: PreviewProvider {
    static var previews: some View {
        SettingsView()
    }
}
