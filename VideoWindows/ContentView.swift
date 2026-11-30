//
//  ContentView.swift
//  VideoWindows
//
//  Created by Stuart Rankin on 11/30/26.
//

import SwiftUI

struct ContentView: View
{
    @State private var ViewOption: ViewOptions = .Monitor
    /// The portal settings; the input source is shared with the Input menu, and the window count with Portals > Count.
    @Environment(PortalSettings.self) private var Portal
    /// What is typed in the window count field, applied to `Portal.WindowCount` on Return or when the field loses focus.
    @State private var WindowCountInput: String = ""
    /// True while the window count field has keyboard focus.
    @FocusState private var WindowCountFocused: Bool
    
    var body: some View
    {
        VStack
        {
            HStack
            {
                // The settings come from the environment; @Bindable gives the picker a binding to them.
                @Bindable var Portal = self.Portal
                Picker("Input Source", selection: $Portal.InputSource)
                {
                    // Each tag has the same type as the selection, so picking a segment changes it.
                    ForEach(InputSources.allCases, id: \.self)
                    {
                        Source in
                        Text(Source.rawValue)
                            .tag(Source)
                    }
                }
                .pickerStyle(.segmented)
                Spacer()
            }
            HStack
            {
                Picker("View Options", selection: $ViewOption)
                {
                    ForEach(ViewOptions.allCases, id: \.self)
                    {
                        SomeOption in
                        Text(SomeOption.rawValue)
                            .tag(SomeOption)
                    }
                }
                .pickerStyle(.segmented)
                Spacer()
            }
            HStack
            {
                Text("Initial window count")
                TextField("", text: $WindowCountInput)
                    .frame(width: 50)
                    .focused($WindowCountFocused)
                    // onSubmit only runs for Return, so leaving the field (Tab, or clicking elsewhere) applies the count too.
                    .onSubmit(ApplyWindowCount)
                    .onChange(of: WindowCountFocused)
                    {
                        _, IsFocused in
                        if !IsFocused
                        {
                            ApplyWindowCount()
                        }
                    }
                Spacer()
            }
            // The count can also change from the Portals menu, so the field follows it.
            .onChange(of: Portal.WindowCount, initial: true)
            {
                _, NewCount in
                WindowCountInput = String(NewCount)
            }
        }
        .padding()
    }

    /// Uses the typed window count if it's a number the Portals menu offers; otherwise puts the current count back in the field.
    func ApplyWindowCount()
    {
        if let NewCount = Int(WindowCountInput.trimmingCharacters(in: .whitespaces)), PortalSettings.CountRange.contains(NewCount)
        {
            Portal.WindowCount = NewCount
        }
        WindowCountInput = String(Portal.WindowCount)
    }
}

#Preview
{
    ContentView()
        .environment(PortalSettings())
}
