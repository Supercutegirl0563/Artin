
//
//  DynamicIslandTest.swift
//  Artin
//
//  Created by Alvin Phyo Htet on 15/11/26.
//

import SwiftUI
import UIKit
import NotchMyProblem

struct DynamicIslandTest: View {
    var postcardMode = false

    @State private var isExpanded = false
    @State private var postcardDrawingBounds = CGRect.zero
    @State private var isSendingPostcard = false
    @State private var isEnvelopeClosed = false
    @State private var didFinishPostcard = false
    
    @State private var BrushList: [String] = ["Pen", "Marker", "Eraser"]
    
    @State private var selectedBrush: String? = nil
    
    @State private var HapticPlaying: Bool = false
    
    @State private var BrushThickeness: Double = 12
    
    @State private var BrushOpacity: Double = 0.85
    
    @State private var selectedControlRow = 0
    @State private var controlRowFrames: [Int: CGRect] = [:]
    @State private var activeGestureRow: Int?
    @State private var previousDragTranslation = CGSize.zero
    @State private var verticalSelectionApplied = false
    @State private var dragAxis = 0
    @State private var brushSwipeRemainder: CGFloat = 0
    @State private var horizontalHapticRemainder: CGFloat = 0
    @State private var horizontalHapticTick = 0
    @State private var paletteSelectionHapticTick = 0
    @State private var isShowingAppleColorPicker = false
    @State private var didChangeCustomColor = false
    @State private var selectedBrushColor: Color = .yellow
    @State private var paletteColors: [Color] = [.yellow, .cyan, .pink, .green, .white]
    @State private var selectedPaletteIndex = 0
    @State private var isCustomColorSelected = false
    @State private var paletteSwipeRemainder: CGFloat = 0
    @State private var newPaletteColor: Color = .blue
    @State private var drawingStrokes: [DrawingStroke] = []
    @State private var activeDrawingStroke: DrawingStroke?
    @State private var drawingStartHapticTick = 0
    @State private var drawingHoldHapticTask: Task<Void, Never>?
    @State private var didPlayDrawingHapticForCurrentHold = false
    @State private var toolboxTapCount = 0
    @State private var lastToolboxTapDate: Date?
    @State private var pendingCustomColorTap: Task<Void, Never>?
    
    var body: some View {
        
        GeometryReader { geo in
            let cardWidth = min(geo.size.width - 56, 350)
            let cardHeight = cardWidth / 1.48
            let cardCenter = CGPoint(x: geo.size.width / 2, y: geo.size.height * 0.45)
            let envelopeCenter = CGPoint(x: geo.size.width / 2, y: geo.size.height * 0.72)

            ZStack {
                if postcardMode {
                    Color(red: 0.91, green: 0.90, blue: 0.87)
                        .ignoresSafeArea()

                    PostcardEnvelopeBack()
                        .frame(width: cardWidth * 1.08, height: cardHeight * 0.67)
                        .position(envelopeCenter)
                        .zIndex(0)

                    PostcardArtworkView(
                        strokes: drawingStrokes,
                        activeStroke: activeDrawingStroke,
                        width: cardWidth,
                        height: cardHeight
                    )
                    .frame(width: cardWidth, height: cardHeight)
                    .position(cardCenter)
                    .offset(y: isSendingPostcard ? geo.size.height * 0.24 : 0)
                    .rotation3DEffect(
                        .degrees(isSendingPostcard ? 58 : 0),
                        axis: (x: 1, y: 0, z: 0),
                        anchor: .center,
                        perspective: 0.65
                    )
                    .scaleEffect(isSendingPostcard ? 0.82 : 1)
                    .shadow(color: .black.opacity(0.18), radius: 18, y: 12)
                    .zIndex(1)
                    .animation(.spring(response: 0.85, dampingFraction: 0.82), value: isSendingPostcard)

                    PostcardEnvelopeFront(isClosed: isEnvelopeClosed)
                        .frame(width: cardWidth * 1.08, height: cardHeight * 0.67)
                        .position(envelopeCenter)
                        .zIndex(2)

                    VStack {
                        Spacer()
                        if didFinishPostcard {
                            Label("Your postcard is ready!", systemImage: "checkmark.seal.fill")
                                .font(.headline)
                                .foregroundStyle(Color(red: 0.24, green: 0.35, blue: 0.29))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 16)
                                .background(.white, in: Capsule())
                                .onTapGesture(perform: resetPostcard)
                        } else {
                            Button(action: finishPostcard) {
                                Label("Slide into envelope", systemImage: "envelope.fill")
                                    .font(.headline)
                                    .foregroundStyle(.white)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 16)
                                    .background(Color(red: 0.29, green: 0.42, blue: 0.35), in: Capsule())
                            }
                            .buttonStyle(.plain)
                            .disabled(isSendingPostcard)
                        }
                    }
                    .padding(.horizontal, 24)
                    .padding(.bottom, 24)
                    .zIndex(3)
                    .allowsHitTesting(!isExpanded)
                } else {
                    Color(
                        red: 145.0 / 255.0,
                        green: 187.0 / 255.0,
                        blue: 255.0 / 255.0
                    )
                    .ignoresSafeArea()

                    Canvas { context, _ in
                        for stroke in drawingStrokes {
                            render(stroke, in: &context)
                        }
                        if let activeDrawingStroke {
                            render(activeDrawingStroke, in: &context)
                        }
                    }
                    .ignoresSafeArea()
                    .allowsHitTesting(false)
                }

                if postcardMode {
                    Color.clear
                        .onAppear {
                            updatePostcardDrawingBounds(cardCenter: cardCenter, width: cardWidth, height: cardHeight)
                        }
                        .onChange(of: geo.size) { _, _ in
                            updatePostcardDrawingBounds(cardCenter: cardCenter, width: cardWidth, height: cardHeight)
                        }
                }

                if let rect = NotchMyProblem.shared.adjustedExclusionRect {
                    
                    let lineWidth: CGFloat = 6
                    let padding: CGFloat = 1
                    
                    let width = rect.width + padding * 2 + (isExpanded ? 220 : 0)
                    let height = rect.height + padding * 2 + (isExpanded ? 340 : 0)
                    
                    let ringColor = Color.white.opacity(0.2)
                    
                    let islandShape = RoundedRectangle(
                        cornerRadius: 22,
                        style: .continuous
                    )
                    
                    ZStack {
                        
                        // Visible Dynamic Island
                        islandShape
                            .fill(Color.black)
                            .frame(
                                width: width + 5,
                                height: height + 5
                            )
                            .overlay {
                                
                                // Blue outer ring
                                islandShape
                                    .stroke(
                                        ringColor,
                                        lineWidth: lineWidth
                                    )
                            }
                            .shadow(
                                color: ringColor.opacity(0.8),
                                radius: 9
                            )
                            .shadow(
                                color: .black.opacity(0.2),
                                radius: 8,
                                y: 5
                            )
                        
                        // Content inside Dynamic Island
                        VStack(spacing: 8) {
                            
                            // Brush selection
                            
                            GeometryReader { outerGeo in
                                let itemWidth = outerGeo.size.width / 3
                                let edgePadding = max(0, (outerGeo.size.width - itemWidth) / 2)
                                let centerPoint = outerGeo.frame(in: .global).midX
                                
                                ScrollViewReader { proxy in
                                    ScrollView(.horizontal, showsIndicators: false) {
                                        HStack(spacing: 0) {
                                            ForEach(BrushList, id: \.self) { brush in
                                                GeometryReader { itemGeo in
                                                    let itemMidX = itemGeo.frame(in: .global).midX
                                                    let isCentered = abs(centerPoint - itemMidX) < (itemWidth / 2)
                                                    
                                                    BrushOptionView(brush: brush, isCentered: isCentered, itemWidth: itemWidth) {
                                                        selectedControlRow = 0
                                                        withAnimation(.snappy(duration: 0.25)) {
                                                            selectedBrush = brush
                                                        }
                                                    }
                                                }
                                                .frame(width: itemWidth, height: 50)
                                                .id(brush)
                                                .opacity(isExpanded ? 1 : 0)
                                                .disabled(!isExpanded)
                                            }
                                        }
                                        .scrollTargetLayout()
                                    }
                                    .contentMargins(.horizontal, edgePadding, for: .scrollContent)
                                    .scrollTargetBehavior(.viewAligned)
                                    .scrollPosition(id: $selectedBrush, anchor: .center)
                                    .sensoryFeedback(.selection, trigger: selectedBrush) { oldValue, newValue in
                                        oldValue != nil && newValue != nil && isExpanded
                                    }
                                    .onChange(of: isExpanded) { _, expanded in
                                        if expanded {
                                            let target = selectedBrush ?? "Marker"
                                            selectedBrush = nil
                                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                                                selectedBrush = target
                                                proxy.scrollTo(target, anchor: .center)
                                            }
                                        }
                                    }
                                    .onChange(of: outerGeo.size.width) { _, newWidth in
                                        if isExpanded, newWidth > 0, let current = selectedBrush {
                                            proxy.scrollTo(current, anchor: .center)
                                        }
                                    }
                                    .onAppear {
                                        if selectedBrush == nil {
                                            selectedBrush = "Marker"
                                        }
                                    }
                                }
                            }
                            .frame(height: 48)
                            .background(Color.white.opacity(0.14), in: Capsule())
                            .overlay {
                                selectionRectangle(for: 0)
//                                    .padding(.horizontal, -6)
//                                    .padding(.vertical, -5)
                            }
                            .contentShape(Capsule())
                            .background(controlRowFrame(for: 0))
                            
                            // Brush thickness
                            HStack(spacing: 12) {
                                VStack(alignment: .leading, spacing: 4) {
                                    HStack {
                                        Text("Thickness")
                                        Spacer()
                                        Text("\(Int(BrushThickeness)) pt")
                                            .monospacedDigit()
                                    }
                                    .font(.subheadline)
                                    .foregroundStyle(.white)

                                    Slider(value: $BrushThickeness, in: 1...70, onEditingChanged: { isEditing in
                                        if isEditing {
                                            selectedControlRow = 1
                                        }
                                    })
                                    .tint(.yellow)
                                }
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 4)
                            .background {
                                selectionRectangle(for: 1)
                            }
                            .opacity(isExpanded ? 1 : 0)
                            .disabled(!isExpanded)
                            .background(controlRowFrame(for: 1))
                            
                            // Brush opacity
                            HStack(spacing: 12) {
                                VStack(alignment: .leading, spacing: 4) {
                                    HStack {
                                        Text("Opacity")
                                        Spacer()
                                        Text("\(Int(BrushOpacity * 100))%")
                                            .monospacedDigit()
                                    }
                                    .font(.subheadline)
                                    .foregroundStyle(.white)

                                    Slider(value: $BrushOpacity, in: 0...1, onEditingChanged: { isEditing in
                                        if isEditing {
                                            selectedControlRow = 2
                                        }
                                    })
                                    .tint(.yellow)
                                }

                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 4)
                            .background {
                                selectionRectangle(for: 2)
                            }
                            .opacity(isExpanded ? 1 : 0)
                            .disabled(!isExpanded)
                            .background(controlRowFrame(for: 2))
                            // Preview
                            HStack(spacing: 12) {
                                BrushStrokePreview(
                                    color: selectedBrushColor,
                                    opacity: BrushOpacity,
                                    thickness: BrushThickeness
                                )
                                .frame(width: 80, height: 80)
                                // Color palette and custom color picker
                                VStack(spacing: 12) {
                                    ScrollViewReader { paletteScrollProxy in
                                        ScrollView(.horizontal, showsIndicators: false) {
                                            HStack(spacing: 6) {
                                                ForEach(paletteColors.indices, id: \.self) { index in
                                                    Button {
                                                        selectedControlRow = 3
                                                        if selectedPaletteIndex != index || isCustomColorSelected {
                                                            paletteSelectionHapticTick += 1
                                                        }
                                                        selectedPaletteIndex = index
                                                        isCustomColorSelected = false
                                                        selectedBrushColor = paletteColors[index]
                                                    } label: {
                                                        Circle()
                                                            .fill(paletteColors[index])
                                                            .frame(width: 28, height: 28)
                                                            .overlay {
                                                                Circle()
                                                                    .stroke(
                                                                        Color.blue.opacity(!isCustomColorSelected && selectedPaletteIndex == index ? 1 : 0),
                                                                        lineWidth: 3
                                                                    )
                                                                    .padding(-4)
                                                            }
                                                    }
                                                    .buttonStyle(.plain)
                                                    .padding(.vertical, 7)
                                                    .id(index)
                                                }
                                            }
                                        }
                                        .frame(maxWidth: 180)
                                        .onChange(of: selectedPaletteIndex) { _, index in
                                            withAnimation(.easeInOut(duration: 0.2)) {
                                                paletteScrollProxy.scrollTo(index, anchor: .center)
                                            }
                                        }
                                    }

                                    Button {
                                        selectedControlRow = 3
                                        isCustomColorSelected = true
                                        isShowingAppleColorPicker = true
                                    } label: {
                                        ZStack {
                                            Circle()
                                                .stroke(
                                                    AngularGradient(
                                                        colors: [.red, .orange, .yellow, .green, .cyan, .blue, .purple, .pink, .red],
                                                        center: .center
                                                    ),
                                                    lineWidth: 4
                                                )
                                                .frame(width: 36, height: 36)
                                            Circle()
                                                .stroke(
                                                    Color.blue.opacity(isCustomColorSelected ? 1 : 0),
                                                    lineWidth: 3
                                                )
                                                .frame(width: 44, height: 44)
                                            Image(systemName: "plus")
                                                .font(.system(size: 18, weight: .medium))
                                                .foregroundStyle(.white)
                                        }
                                    }
                                    .buttonStyle(.plain)
                                    .frame(width: 44, height: 44)
                                    .accessibilityLabel("Add custom color")
                                }
                                .frame(maxWidth: .infinity)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 4)
                            .background {
                                selectionRectangle(for: 3)
                                    .padding(.horizontal, -6)
                                    .padding(.vertical, -8)
                                    .offset(y: 10)
                            }
                            .opacity(isExpanded ? 1 : 0)
                            .disabled(!isExpanded)
                            .background(controlRowFrame(for: 3))
                            
                        }
                        .frame(
                            width: width - 10,
                            height: height - 10
                        )
                        .multilineTextAlignment(.center)
                        .animation(
                            .spring(response: 0.4, dampingFraction: 0.7),
                            value: isExpanded
                        )
                    }
                    .position(
                        x: rect.midX,
                        y: (rect.minY - 2) + padding + height / 2
                    )
                }
            }
            .coordinateSpace(name: "toolboxRows")
            .onPreferenceChange(ControlRowFramesKey.self) { controlRowFrames = $0 }
            .statusBarHidden(true)
            .sensoryFeedback(.selection, trigger: selectedControlRow) { oldValue, newValue in
                oldValue != newValue && newValue != 3
            }
            .sensoryFeedback(.selection, trigger: paletteSelectionHapticTick)
            .sensoryFeedback(.selection, trigger: horizontalHapticTick)
            .sensoryFeedback(.impact(weight: .light), trigger: drawingStartHapticTick)
            .simultaneousGesture(
                TapGesture().onEnded {
                    registerToolboxTap()
                }
            )
            .onChange(of: newPaletteColor) { _, newColor in
                selectedBrushColor = newColor
                didChangeCustomColor = true
            }
            .simultaneousGesture(
                    holdToDrawGesture,
                    isEnabled: !isExpanded && (!postcardMode || (!isSendingPostcard && !didFinishPostcard))
                )
            .simultaneousGesture(
                DragGesture(minimumDistance: 8, coordinateSpace: .named("toolboxRows"))
                    .onChanged { value in
                        guard isExpanded else { return }

                        let translation = value.translation
                        let deltaX = translation.width - previousDragTranslation.width

                        if dragAxis == 0 {
                            activeGestureRow = controlRowFrames.first {
                                $0.value.contains(value.startLocation)
                            }?.key
                            if let activeGestureRow {
                                selectedControlRow = activeGestureRow
                            }

                            if abs(translation.width) > 8, abs(translation.width) > abs(translation.height) {
                                dragAxis = 1
                            } else if abs(translation.height) > 8, abs(translation.height) > abs(translation.width) {
                                dragAxis = 2
                            }
                        }

                        if dragAxis == 2,
                           abs(translation.height) >= 30,
                           !verticalSelectionApplied {
                            let direction = translation.height > 0 ? 1 : -1
                            if selectedControlRow == 3, direction > 0, !isCustomColorSelected {
                                isCustomColorSelected = true
                            } else if selectedControlRow == 3, direction < 0, isCustomColorSelected {
                                isCustomColorSelected = false
                            } else {
                                selectedControlRow = (selectedControlRow + direction + 4) % 4
                                if selectedControlRow == 3,
                                   selectedPaletteIndex < 0,
                                   !isCustomColorSelected {
                                    selectedPaletteIndex = 0
                                }
                            }
                            verticalSelectionApplied = true
                        } else if dragAxis == 1 {
                            let activeRow = activeGestureRow ?? selectedControlRow
                            selectedControlRow = activeRow
                            if activeRow == 0 {
                                brushSwipeRemainder += deltaX
                                if abs(brushSwipeRemainder) >= 40 {
                                    let brushDirection = brushSwipeRemainder < 0 ? 1 : -1
                                    let currentIndex = BrushList.firstIndex(of: selectedBrush ?? "Marker") ?? 0
                                    let nextIndex = min(BrushList.count - 1, max(0, currentIndex + brushDirection))
                                    selectedBrush = BrushList[nextIndex]
                                    brushSwipeRemainder = 0
                                }
                            } else if activeRow == 1 {
                                BrushThickeness = min(70, max(1, BrushThickeness + deltaX * 0.7))
                            } else if activeRow == 2 {
                                BrushOpacity = min(1, max(0, BrushOpacity + deltaX / 200))
                            } else {
                                paletteSwipeRemainder += deltaX
                                while abs(paletteSwipeRemainder) >= 40 {
                                    let paletteDirection = paletteSwipeRemainder < 0 ? 1 : -1
                                    let previousPaletteIndex = selectedPaletteIndex
                                    let wasCustomColorSelected = isCustomColorSelected
                                    let nextPaletteIndex: Int
                                    if isCustomColorSelected {
                                        nextPaletteIndex = paletteDirection > 0 ? 0 : paletteColors.count - 1
                                    } else {
                                        nextPaletteIndex = min(
                                            paletteColors.count - 1,
                                            max(0, selectedPaletteIndex + paletteDirection)
                                        )
                                    }

                                    guard wasCustomColorSelected || nextPaletteIndex != previousPaletteIndex else {
                                        paletteSwipeRemainder = 0
                                        break
                                    }

                                    selectedPaletteIndex = nextPaletteIndex
                                    isCustomColorSelected = false
                                    selectedBrushColor = paletteColors[selectedPaletteIndex]
                                    paletteSelectionHapticTick += 1
                                    paletteSwipeRemainder += CGFloat(paletteDirection) * 40
                                }
                            }

                            if activeRow == 1 || activeRow == 2 {
                                horizontalHapticRemainder += abs(deltaX)
                                if horizontalHapticRemainder >= 10 {
                                    horizontalHapticTick += 1
                                    horizontalHapticRemainder = 0
                                }
                            }
                        }

                        previousDragTranslation = translation
                    }
                    .onEnded { _ in
                        previousDragTranslation = .zero
                        verticalSelectionApplied = false
                        dragAxis = 0
                        activeGestureRow = nil
                        brushSwipeRemainder = 0
                        paletteSwipeRemainder = 0
                        horizontalHapticRemainder = 0
                    }
            )
        }
        .ignoresSafeArea()
        .sheet(isPresented: $isShowingAppleColorPicker, onDismiss: finishCustomColorSelection) {
            AppleColorPicker(color: $newPaletteColor)
                .ignoresSafeArea()
        }
    }
    
    private func registerToolboxTap() {
        let now = Date()
        if let lastToolboxTapDate,
           now.timeIntervalSince(lastToolboxTapDate) <= 0.5 {
            toolboxTapCount += 1
        } else {
            pendingCustomColorTap?.cancel()
            pendingCustomColorTap = nil
            toolboxTapCount = 1
        }
        lastToolboxTapDate = now

        if toolboxTapCount >= 3 {
            pendingCustomColorTap?.cancel()
            pendingCustomColorTap = nil
            toolboxTapCount = 0
            lastToolboxTapDate = nil
            withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                isExpanded.toggle()
            }
            return
        }

        guard toolboxTapCount == 1,
              isExpanded,
              selectedControlRow == 3,
              isCustomColorSelected else {
            pendingCustomColorTap?.cancel()
            pendingCustomColorTap = nil
            return
        }

        pendingCustomColorTap?.cancel()
        pendingCustomColorTap = Task { @MainActor in
            do {
                try await Task.sleep(nanoseconds: 500_000_000)
            } catch {
                return
            }

            guard !Task.isCancelled,
                  toolboxTapCount == 1,
                  isExpanded,
                  selectedControlRow == 3,
                  isCustomColorSelected else { return }

            toolboxTapCount = 0
            lastToolboxTapDate = nil
            isShowingAppleColorPicker = true
            pendingCustomColorTap = nil
        }
    }

    private func updatePostcardDrawingBounds(cardCenter: CGPoint, width: CGFloat, height: CGFloat) {
        postcardDrawingBounds = CGRect(
            x: cardCenter.x - width / 2,
            y: cardCenter.y - height / 2,
            width: width,
            height: height
        )
    }

    private func canDraw(from point: CGPoint) -> Bool {
        !postcardMode || postcardDrawingBounds.contains(point)
    }

    private func drawingPoint(for point: CGPoint) -> CGPoint {
        guard postcardMode else { return point }
        return CGPoint(
            x: point.x - postcardDrawingBounds.minX,
            y: point.y - postcardDrawingBounds.minY
        )
    }

    private func finishPostcard() {
        guard !isSendingPostcard, !didFinishPostcard else { return }
        isExpanded = false

        withAnimation(.spring(response: 0.85, dampingFraction: 0.82)) {
            isSendingPostcard = true
        }

        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(900))
            withAnimation(.spring(response: 0.55, dampingFraction: 0.78)) {
                isEnvelopeClosed = true
            }
            try? await Task.sleep(for: .milliseconds(550))
            didFinishPostcard = true
        }
    }

    private func resetPostcard() {
        drawingStrokes.removeAll()
        activeDrawingStroke = nil
        isSendingPostcard = false
        isEnvelopeClosed = false
        didFinishPostcard = false
    }

    private var holdToDrawGesture: some Gesture {
        LongPressGesture(minimumDuration: 0.4, maximumDistance: 20)
            .sequenced(before: DragGesture(minimumDistance: 0, coordinateSpace: .local))
            .onChanged { value in
                guard !isExpanded else { return }
                if case .first(true) = value {
                    scheduleDrawingStartHaptic()
                    return
                }
                if case .first(false) = value {
                    cancelDrawingStartHaptic()
                    return
                }
                guard case .second(true, let drag?) = value else { return }
                guard canDraw(from: drag.startLocation) else { return }

                if activeDrawingStroke == nil {
                    activeDrawingStroke = DrawingStroke(
                        points: [drawingPoint(for: drag.startLocation)],
                        color: selectedBrushColor,
                        lineWidth: CGFloat(BrushThickeness),
                        opacity: BrushOpacity
                    )
                }

                guard var stroke = activeDrawingStroke else { return }
                let point = drawingPoint(for: drag.location)
                if stroke.points.last != point {
                    stroke.points.append(point)
                    activeDrawingStroke = stroke
                }
            }
            .onEnded { value in
                cancelDrawingStartHaptic()
                defer { activeDrawingStroke = nil }
                guard !isExpanded, case .second(true, let drag?) = value else { return }
                guard !postcardMode || (postcardDrawingBounds.contains(drag.startLocation) && activeDrawingStroke != nil) else { return }

                var stroke = activeDrawingStroke ?? DrawingStroke(
                    points: [drawingPoint(for: drag.startLocation)],
                    color: selectedBrushColor,
                    lineWidth: CGFloat(BrushThickeness),
                    opacity: BrushOpacity
                )
                let point = drawingPoint(for: drag.location)
                if stroke.points.last != point {
                    stroke.points.append(point)
                }
                drawingStrokes.append(stroke)
            }
    }

    private func scheduleDrawingStartHaptic() {
        guard drawingHoldHapticTask == nil, !didPlayDrawingHapticForCurrentHold else { return }
        drawingHoldHapticTask = Task { @MainActor in
            do {
                try await Task.sleep(nanoseconds: 400_000_000)
            } catch {
                return
            }
            guard !Task.isCancelled, !isExpanded else { return }
            drawingStartHapticTick += 1
            didPlayDrawingHapticForCurrentHold = true
            drawingHoldHapticTask = nil
        }
    }

    private func cancelDrawingStartHaptic() {
        drawingHoldHapticTask?.cancel()
        drawingHoldHapticTask = nil
        didPlayDrawingHapticForCurrentHold = false
    }

    private func render(_ stroke: DrawingStroke, in context: inout GraphicsContext) {
        guard let firstPoint = stroke.points.first else { return }
        let color = stroke.color.opacity(stroke.opacity)

        if stroke.points.count == 1 {
            let dotRect = CGRect(
                x: firstPoint.x - stroke.lineWidth / 2,
                y: firstPoint.y - stroke.lineWidth / 2,
                width: stroke.lineWidth,
                height: stroke.lineWidth
            )
            context.fill(Path(ellipseIn: dotRect), with: .color(color))
            return
        }

        var path = Path()
        path.move(to: firstPoint)
        for point in stroke.points.dropFirst() {
            path.addLine(to: point)
        }
        context.stroke(
            path,
            with: .color(color),
            style: StrokeStyle(lineWidth: stroke.lineWidth, lineCap: .round, lineJoin: .round)
        )
    }

    private func finishCustomColorSelection() {
        selectedBrushColor = newPaletteColor
        if didChangeCustomColor {
            paletteColors.append(newPaletteColor)
            if paletteColors.count > 15 {
                paletteColors.remove(at: 5)
                if selectedPaletteIndex > 5 {
                    selectedPaletteIndex -= 1
                }
            }
        }
        isCustomColorSelected = true
        didChangeCustomColor = false
    }
    
    private func controlRowFrame(for row: Int) -> some View {
        GeometryReader { geometry in
            Color.clear.preference(
                key: ControlRowFramesKey.self,
                value: [row: geometry.frame(in: .named("toolboxRows"))]
            )
        }
    }
    
    @ViewBuilder
    private func selectionRectangle(for row: Int) -> some View {
        let isSelected = isExpanded && selectedControlRow == row
        
        if row == 0 {
            Capsule()
                .fill(Color.blue.opacity(0))
                .overlay {
                    Capsule()
                        .stroke(Color.blue.opacity(isSelected ? 0.9 : 0), lineWidth: 3)
                }
        } else {
            Rectangle()
                .fill(Color.blue.opacity(0))
                .overlay {
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color.blue.opacity(isSelected ? 0.9 : 0), lineWidth: 3)
                }
        }
    }
}

private struct DrawingStroke {
    var points: [CGPoint]
    let color: Color
    let lineWidth: CGFloat
    let opacity: Double
}

private struct PostcardArtworkView: View {
    let strokes: [DrawingStroke]
    let activeStroke: DrawingStroke?
    let width: CGFloat
    let height: CGFloat

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.white)

            Canvas { context, _ in
                for stroke in strokes {
                    draw(stroke, in: &context)
                }
                if let activeStroke {
                    draw(activeStroke, in: &context)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(Color.black.opacity(0.07), lineWidth: 1)
        }
        .frame(width: width, height: height)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .allowsHitTesting(false)
    }

    private func draw(_ stroke: DrawingStroke, in context: inout GraphicsContext) {
        guard let firstPoint = stroke.points.first else { return }
        let ink = stroke.color.opacity(stroke.opacity)

        if stroke.points.count == 1 {
            let dot = CGRect(
                x: firstPoint.x - stroke.lineWidth / 2,
                y: firstPoint.y - stroke.lineWidth / 2,
                width: stroke.lineWidth,
                height: stroke.lineWidth
            )
            context.fill(Path(ellipseIn: dot), with: .color(ink))
            return
        }

        var path = Path()
        path.move(to: firstPoint)
        for point in stroke.points.dropFirst() {
            path.addLine(to: point)
        }
        context.stroke(
            path,
            with: .color(ink),
            style: StrokeStyle(lineWidth: stroke.lineWidth, lineCap: .round, lineJoin: .round)
        )
    }
}

private struct PostcardEnvelopeBack: View {
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color(red: 0.79, green: 0.70, blue: 0.57))

            EnvelopePocketShape()
                .fill(Color(red: 0.91, green: 0.84, blue: 0.72))

            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color.black.opacity(0.08), lineWidth: 1)
        }
        .shadow(color: .black.opacity(0.13), radius: 14, y: 9)
    }
}

private struct PostcardEnvelopeFront: View {
    let isClosed: Bool

    var body: some View {
        ZStack {
            EnvelopePocketShape()
                .fill(Color(red: 0.94, green: 0.87, blue: 0.75))

            EnvelopePocketShape()
                .stroke(Color(red: 0.72, green: 0.62, blue: 0.49).opacity(0.45), lineWidth: 1)

            EnvelopeFlapShape()
                .fill(Color(red: 0.97, green: 0.91, blue: 0.81))
                .overlay {
                    EnvelopeFlapShape()
                        .stroke(Color(red: 0.72, green: 0.62, blue: 0.49).opacity(0.45), lineWidth: 1)
                }
                .rotation3DEffect(
                    .degrees(isClosed ? 0 : 180),
                    axis: (x: 1, y: 0, z: 0),
                    anchor: .top,
                    perspective: 0.55
                )
                .animation(.spring(response: 0.55, dampingFraction: 0.78), value: isClosed)
        }
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .allowsHitTesting(false)
    }
}

private struct EnvelopePocketShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY + rect.height * 0.34))
        path.addLine(to: CGPoint(x: rect.midX, y: rect.minY + rect.height * 0.72))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY + rect.height * 0.34))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

private struct EnvelopeFlapShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY + rect.height * 0.34))
        path.addLine(to: CGPoint(x: rect.midX, y: rect.minY + rect.height * 0.74))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY + rect.height * 0.34))
        path.closeSubpath()
        return path
    }
}

private struct AppleColorPicker: UIViewControllerRepresentable {
    @Binding var color: Color
    
    func makeUIViewController(context: Context) -> UIColorPickerViewController {
        let controller = UIColorPickerViewController()
        controller.delegate = context.coordinator
        controller.supportsAlpha = false
        controller.selectedColor = UIColor(color)
        return controller
    }
    
    func updateUIViewController(_ controller: UIColorPickerViewController, context: Context) {
        let selectedColor = UIColor(color)
        if !controller.selectedColor.isEqual(selectedColor) {
            controller.selectedColor = selectedColor
        }
    }
    
    func makeCoordinator() -> Coordinator {
        Coordinator(color: $color)
    }
    
    @MainActor
    final class Coordinator: NSObject, UIColorPickerViewControllerDelegate {
        @Binding private var color: Color
        
        init(color: Binding<Color>) {
            _color = color
        }
        
        func colorPickerViewController(
            _ viewController: UIColorPickerViewController,
            didSelect color: UIColor,
            continuously: Bool
        ) {
            self.color = Color(uiColor: color)
        }
    }
}

private struct BrushOptionView: View {
    let brush: String
    let isCentered: Bool
    let itemWidth: CGFloat
    let onSelect: () -> Void
    
    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: brush == "Eraser" ? "eraser.fill" : (brush == "Marker" ? "highlighter" : "pencil"))
            Text(brush)
        }
        .font(.body)
        .fontWeight(isCentered ? .semibold : .regular)
        .foregroundStyle(isCentered ? .black : .white.opacity(0.65))
        .frame(width: itemWidth, height: 44)
        .background(isCentered ? Color.yellow : Color.clear, in: Capsule())
        .padding(.vertical, 2)
        .visualEffect { content, proxy in
            let frame = proxy.frame(in: .scrollView)
            let scrollMidX = proxy.bounds(of: .scrollView)?.midX ?? 0
            let distance = abs(scrollMidX - frame.midX)
            let progress = max(0, 1 - distance / itemWidth)
            return content.scaleEffect(1 + 0.15 * progress)
        }
        .contentShape(Rectangle())
        .onTapGesture(perform: onSelect)
    }
}

private struct ControlRowFramesKey: PreferenceKey {
    static var defaultValue: [Int: CGRect] = [:]
    
    static func reduce(value: inout [Int: CGRect], nextValue: () -> [Int: CGRect]) {
        value.merge(nextValue(), uniquingKeysWith: { _, newValue in newValue })
    }
}

private struct BrushStrokePreview: View {
    let color: Color
    let opacity: Double
    let thickness: Double

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Color.white.opacity(0.14))

                Canvas { context, size in
                    var strokePath = Path()
                    strokePath.move(to: CGPoint(x: size.width * 0.16, y: size.height * 0.79))
                    strokePath.addCurve(
                        to: CGPoint(x: size.width * 0.83, y: size.height * 0.20),
                        control1: CGPoint(x: size.width * 0.28, y: size.height * 0.72),
                        control2: CGPoint(x: size.width * 0.64, y: size.height * 0.29)
                    )
                    context.stroke(
                        strokePath,
                        with: .color(color.opacity(opacity)),
                        style: StrokeStyle(lineWidth: thickness, lineCap: .round, lineJoin: .round)
                    )
                }
                .padding(8)
            }
        }
    }
}

#Preview {
    DynamicIslandTest()
}
