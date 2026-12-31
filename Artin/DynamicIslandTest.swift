
//
//  DynamicIslandTest.swift
//  Artin
//
//  Created by Alvin Phyo Htet on 15/11/26.
//

import SwiftUI
import UIKit
import HandDrawnFont
import Photos
import LinkPresentation
import UniformTypeIdentifiers
import NotchMyProblem

struct DynamicIslandTest: View {
    var postcardMode = false
    var isDrawingEnabled = true
    var isToolboxPreview = false
    var drawingBackgroundColor: Color? = nil
    var accentColor: Color = .blue
    var sessionTimerText: String? = nil
    var onExpandedChanged: ((Bool) -> Void)? = nil
    var onDrawingFinished: (() -> Void)? = nil
    var isDrawingFinalized = false

    @State private var isExpanded = false
    @State private var postcardDrawingBounds = CGRect.zero
    @State private var drawingCanvasBounds = CGRect.zero
    @State private var postcardZoom: CGFloat = 1
    @State private var postcardRotation: Angle = .zero
    @State private var postcardZoomGestureStart: CGFloat = 1
    @State private var postcardRotationGestureStart: Angle = .zero
    @State private var isPinchingCard = false
    @State private var isRotatingCard = false
    @State private var isTransformingCard = false
    @State private var lastCardTransformDate = Date.distantPast
    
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
    @State private var redoStrokes: [DrawingStroke] = []
    @State private var activeDrawingStroke: DrawingStroke?
    @State private var drawingStartHapticTick = 0
    @State private var drawingHoldHapticTask: Task<Void, Never>?
    @State private var didPlayDrawingHapticForCurrentHold = false
    @State private var undoRedoStatus: UndoRedoStatus?
    @State private var undoRedoStatusTask: Task<Void, Never>?
    @State private var toolboxTapCount = 0
    @State private var lastToolboxTapDate: Date?
    @State private var pendingCustomColorTap: Task<Void, Never>?
    @State private var isFinishingPostcard = false
    @State private var isEnvelopePresented = false
    @State private var isCardInsideEnvelope = false
    @State private var postcardFinishOffset: CGFloat = 0
    @State private var postcardDragOffset: CGSize = .zero
    @State private var envelopeCenterY: CGFloat = 0
    @State private var envelopeRotation: Angle = .degrees(90)
    @State private var postcardScreenSize: CGSize = .zero
    @State private var envelopeDropCenterY: CGFloat = 0
    @State private var isAddressZoomed = false
    @State private var isAddressEditingDone = false
    @State private var isPostcardComplete = false
    @State private var didSavePostcardToJournal = false
    @State private var isShareSheetPresented = false
    @State private var letterShareImage: UIImage?
    @State private var envelopeShareImage: UIImage?
    @State private var drawingShareImage: UIImage?
    @State private var didSaveDrawingToJournal = false
    @State private var journalSaveError: String?
    @State private var addressStrokes: [DrawingStroke] = []
    @State private var redoAddressStrokes: [DrawingStroke] = []
    @State private var activeAddressStroke: DrawingStroke?
    @State private var isStampingEnvelope = false
    @State private var stampImpressions: [EnvelopeStampPlacement] = []
    @State private var dustBursts: [StampDustPlacement] = []
    @State private var isStampToolVisible = false
    @State private var isStampToolPressed = false
    @State private var stampToolPosition = CGPoint.zero
    @State private var stampContactPoint = CGPoint.zero
    @State private var stampImpactTick = 0
    
    var body: some View {
        
        GeometryReader { geo in
            let cardWidth = min(geo.size.width - 80, 310)
            let cardHeight = cardWidth / 1.48
            let cardCenter = CGPoint(x: geo.size.width / 2, y: geo.size.height * 0.5)
            let envelopeWidth = min(geo.size.width - 12, 560)
            let envelopeHeight = envelopeWidth / 1.7
            let addressZoomScale: CGFloat = 1.5

            ZStack {
                if postcardMode {
                    (drawingBackgroundColor ?? Color(red: 0.91, green: 0.90, blue: 0.87))
                        .ignoresSafeArea()

                    if isFinishingPostcard {
                        AirmailEnvelopeArtwork()
                            .frame(width: envelopeWidth, height: envelopeHeight)
                            .shadow(color: .black.opacity(0.2), radius: 18, y: 11)
                            .rotationEffect(envelopeRotation)
                            .scaleEffect(isAddressZoomed ? addressZoomScale : 1)
                            .position(
                                x: geo.size.width / 2 - (isAddressZoomed ? envelopeWidth * 0.06 * addressZoomScale : 0),
                                y: envelopeCenterY
                            )
                            .animation(.spring(response: 0.75, dampingFraction: 0.82), value: envelopeCenterY)
                            .animation(.spring(response: 0.75, dampingFraction: 0.82), value: envelopeRotation)
                            .animation(.spring(response: 0.8, dampingFraction: 0.86), value: isAddressZoomed)
                            .allowsHitTesting(false)
                            .zIndex(3)

                        if isAddressZoomed || isAddressEditingDone || isStampingEnvelope {
                            Canvas { context, size in
                                context.clip(to: Path(CGRect(origin: .zero, size: size)))
                                for stroke in addressStrokes {
                                    render(stroke, in: &context)
                                }
                                if let activeAddressStroke {
                                    render(activeAddressStroke, in: &context)
                                }
                            }
                            .frame(width: envelopeWidth, height: envelopeHeight)
                            .scaleEffect(isAddressZoomed ? addressZoomScale : 1)
                            .position(
                                x: geo.size.width / 2 - (isAddressZoomed ? envelopeWidth * 0.06 * addressZoomScale : 0),
                                y: envelopeCenterY
                            )
                            .allowsHitTesting(false)
                            .zIndex(4)
                        }

                        if isStampingEnvelope {
                            ForEach(stampImpressions) { impression in
                                PostalStampImprint()
                                    .position(impression.center)
                                    .zIndex(5)
                            }

                            if stampImpressions.isEmpty && !isStampToolVisible {
                                Text("TAP ENVELOPE TO STAMP")
                                    .font(.system(size: 12, weight: .bold, design: .rounded))
                                    .tracking(1.1)
                                    .foregroundStyle(Color(red: 0.12, green: 0.28, blue: 0.53))
                                    .position(x: geo.size.width / 2, y: envelopeCenterY - envelopeHeight / 2 - 30)
                                    .zIndex(6)
                            }

                            if isStampToolVisible {
                                Image("Stamp")
                                    .resizable()
                                    .scaledToFit()
                                    .frame(width: 190, height: 170)
                                    .scaleEffect(isStampToolPressed ? 0.94 : 1, anchor: .bottom)
                                    .position(stampToolPosition)
                                    .animation(.easeIn(duration: 0.16), value: stampToolPosition)
                                    .animation(.spring(response: 0.12, dampingFraction: 0.5), value: isStampToolPressed)
                                    .transition(.opacity)
                                    .allowsHitTesting(false)
                                    .zIndex(7)
                            }

                            ForEach(dustBursts) { burst in
                                StampDustBurst(startedAt: burst.startedAt)
                                    .position(burst.center)
                                    .allowsHitTesting(false)
                                    .zIndex(8)
                            }
                        }

                    }

                    PostcardArtworkView(
                        strokes: drawingStrokes,
                        activeStroke: activeDrawingStroke,
                        width: cardWidth,
                        height: cardHeight
                    )
                    .frame(width: cardWidth, height: cardHeight)
                    .scaleEffect(effectivePostcardZoom, anchor: .center)
                    .rotationEffect(effectivePostcardRotation, anchor: .center)
                    .scaleEffect(isCardInsideEnvelope ? 0.35 : 1)
                    .opacity(isCardInsideEnvelope ? 0 : 1)
                    .shadow(color: .black.opacity(0.16), radius: 13, y: 9)
                    .position(x: cardCenter.x + postcardDragOffset.width,
                              y: cardCenter.y + postcardFinishOffset + postcardDragOffset.height)
                    .zIndex(2)
                    .contentShape(Rectangle())
                    .gesture(cardIntoEnvelopeGesture, isEnabled: isEnvelopePresented && !isCardInsideEnvelope)
                    .animation(.spring(response: 0.65, dampingFraction: 0.82), value: postcardFinishOffset)
                    .animation(.spring(response: 0.25, dampingFraction: 0.88), value: postcardDragOffset)
                    .animation(.spring(response: 0.55, dampingFraction: 0.82), value: isCardInsideEnvelope)

                    if isEnvelopePresented && !isCardInsideEnvelope && !isCardOverlappingEnvelope {
                        HStack(spacing: 9) {
                            AnimatedSquiggleLine()
                                .frame(width: 34, height: 22)
                            Text("DRAG IT IN")
                                .font(.system(size: 13, weight: .bold, design: .rounded))
                                .tracking(1.2)
                                .foregroundStyle(Color(red: 0.12, green: 0.28, blue: 0.53))
                            AnimatedSquiggleLine()
                                .frame(width: 34, height: 22)
                                .scaleEffect(x: -1, y: 1)
                        }
                        .position(
                            x: geo.size.width / 2,
                            y: envelopeCenterY - envelopeWidth / 2 - 32
                        )
                        .transition(.opacity)
                        .allowsHitTesting(false)
                        .zIndex(1)
                    }
                } else {
                    let canvasBounds = normalDrawingCanvasBounds(for: geo.size)

                    if isToolboxPreview {
                        LinearGradient(
                            colors: [
                                Color(red: 0.97, green: 0.96, blue: 0.94),
                                Color(red: 0.89, green: 0.93, blue: 0.86),
                                Color(red: 0.98, green: 0.97, blue: 0.95)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                        .ignoresSafeArea()
                    } else if let drawingBackgroundColor {
                        drawingBackgroundColor
                            .ignoresSafeArea()
                    } else {
                        Color(
                            red: 145.0 / 255.0,
                            green: 187.0 / 255.0,
                            blue: 255.0 / 255.0
                        )
                        .ignoresSafeArea()
                    }

                    if !isToolboxPreview {
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .fill(.white)
                            .overlay {
                                RoundedRectangle(cornerRadius: 22, style: .continuous)
                                    .stroke(Color.black.opacity(0.08), lineWidth: 1)
                            }
                            .frame(width: canvasBounds.width, height: canvasBounds.height)
                            .position(x: canvasBounds.midX, y: canvasBounds.midY)
                            .offset(y: isDrawingFinalized ? -34 : 0)
                            .animation(.spring(response: 0.5, dampingFraction: 0.86), value: isDrawingFinalized)
                            .shadow(color: .black.opacity(0.12), radius: 14, y: 7)
                            .allowsHitTesting(false)
                            .onAppear {
                                drawingCanvasBounds = canvasBounds
                            }
                            .onChange(of: geo.size) { _, _ in
                                drawingCanvasBounds = normalDrawingCanvasBounds(for: geo.size)
                            }

                        Canvas { context, _ in
                            let canvasShape = RoundedRectangle(cornerRadius: 22, style: .continuous)
                            context.clip(to: canvasShape.path(in: drawingCanvasBounds))
                            for stroke in drawingStrokes {
                                render(stroke, in: &context)
                            }
                            if let activeDrawingStroke {
                                render(activeDrawingStroke, in: &context)
                            }
                        }
                        .offset(y: isDrawingFinalized ? -34 : 0)
                        .animation(.spring(response: 0.5, dampingFraction: 0.86), value: isDrawingFinalized)
                        .allowsHitTesting(false)
                    }
                }

                if isPostcardComplete {
                    Color.clear
                        .frame(width: geo.size.width, height: geo.size.height)
                        .overlay(alignment: .bottom) {
                            VStack(spacing: 12) {
                                Text("Your postcard is ready")
                                    .font(.system(size: 22, weight: .bold, design: .rounded))
                                    .foregroundStyle(Color(red: 0.15, green: 0.18, blue: 0.22))
                                    .padding(.bottom, 2)

                                Button(action: shareCompletedEnvelope) {
                                    Label("Share postcard", systemImage: "square.and.arrow.up")
                                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                                        .foregroundStyle(.white)
                                        .frame(maxWidth: .infinity)
                                        .frame(height: 48)
                                        .background(accentColor, in: RoundedRectangle(cornerRadius: 15, style: .continuous))
                                }
                                .buttonStyle(.plain)

                                Button(action: saveCompletedPostcardToJournal) {
                                    Label(
                                        didSavePostcardToJournal ? "Saved to Journal" : "Save to Journal",
                                        systemImage: didSavePostcardToJournal ? "checkmark" : "book.closed"
                                    )
                                    .font(.system(size: 16, weight: .semibold, design: .rounded))
                                    .foregroundStyle(Color(red: 0.15, green: 0.18, blue: 0.22))
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 48)
                                    .background(.white.opacity(0.82), in: RoundedRectangle(cornerRadius: 15, style: .continuous))
                                }
                                .buttonStyle(.plain)
                                .disabled(didSavePostcardToJournal)
                                .accessibilityHint(didSavePostcardToJournal ? "This postcard and envelope are already in your journal." : "Saves the postcard and envelope in your journal.")

                                Button(action: {}) {
                                    Label("Make another", systemImage: "plus")
                                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                                        .foregroundStyle(Color(red: 0.15, green: 0.18, blue: 0.22))
                                        .frame(maxWidth: .infinity)
                                        .frame(height: 44)
                                        .background(.white.opacity(0.5), in: RoundedRectangle(cornerRadius: 15, style: .continuous))
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(18)
                            .frame(maxWidth: 360)
                            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                            .overlay {
                                RoundedRectangle(cornerRadius: 24, style: .continuous)
                                    .stroke(.white.opacity(0.75), lineWidth: 1)
                            }
                            .shadow(color: .black.opacity(0.12), radius: 18, y: 8)
                            .padding(.horizontal, 18)
                            .padding(.bottom, max(geo.safeAreaInsets.bottom, 16) + 18)
                        }
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                        .zIndex(9)
                }

                if postcardMode {
                    Color.clear
                        .onAppear {
                            updatePostcardDrawingBounds(cardCenter: cardCenter, width: cardWidth, height: cardHeight)
                            postcardScreenSize = geo.size
                            envelopeDropCenterY = geo.size.height * 0.76
                        }
                        .onChange(of: geo.size) { _, _ in
                            updatePostcardDrawingBounds(cardCenter: cardCenter, width: cardWidth, height: cardHeight)
                            postcardScreenSize = geo.size
                            envelopeDropCenterY = geo.size.height * 0.76
                        }
                }

                if let rect = NotchMyProblem.shared.adjustedExclusionRect {
                    
                    let lineWidth: CGFloat = 6
                    let padding: CGFloat = 1
                    let displayedUndoRedoStatus = isExpanded || !isToolboxInteractive ? nil : undoRedoStatus
                    let statusExtension: CGFloat = displayedUndoRedoStatus == nil ? 0 : 56
                    
                    let width = rect.width + padding * 2 + (isExpanded ? 220 : 0) + statusExtension
                    let timerRowHeight: CGFloat = sessionTimerText == nil ? 0 : 48
                    let height = rect.height + padding * 2 + (isExpanded ? 340 + timerRowHeight : 0)
                    let statusCenterOffset = displayedUndoRedoStatus.map { $0.isUndo ? -statusExtension / 2 : statusExtension / 2 } ?? 0
                    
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
                            if isExpanded, let sessionTimerText {
                                HandDrawnText(
                                    sessionTimerText,
                                    style: HandDrawnTextStyle(
                                        glyphHeight: 28,
                                        color: .white,
                                        lineWidth: 1.4
                                    ),
                                    animation: nil
                                )
                                .frame(height: timerRowHeight)
                                .accessibilityLabel("Five-minute drawing timer: \(sessionTimerText)")
                            }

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
                    if let undoRedoStatus = displayedUndoRedoStatus {
                        Color.clear
                            .frame(width: width, height: height)
                            .overlay(alignment: undoRedoStatus.isUndo ? .leading : .trailing) {
                                VStack(spacing: 0) {
                                    Image(systemName: undoRedoStatus.systemImage)
                                        .font(.system(size: 15, weight: .semibold))
                                    Text(undoRedoStatus.isUndo ? "Undo" : "Redo")
                                        .font(.system(size: 8, weight: .semibold, design: .rounded))
                                }
                                .foregroundStyle(.white)
                                .frame(width: 40, height: 30)
                                    .padding(.horizontal, 8)
                            }
                            .transition(.opacity.combined(with: .scale(scale: 0.9)))
                            .allowsHitTesting(false)
                            .zIndex(12)
                    }
                    }
                    .position(
                        x: rect.midX + statusCenterOffset,
                        y: (rect.minY - 2) + padding + height / 2
                    )
                    .allowsHitTesting(isToolboxInteractive)
                    .zIndex(10)
                    .animation(.spring(response: 0.28, dampingFraction: 0.82), value: undoRedoStatus)
                }

                if !isToolboxPreview && !postcardMode && isDrawingFinalized {
                    if let drawingShareImage {
                        HStack(spacing: 10) {
                            Button {
                                guard !didSaveDrawingToJournal else { return }
                                do {
                                    try JournalStore.shared.save(image: drawingShareImage, source: .fiveMinuteDrawing)
                                    withAnimation(.easeInOut(duration: 0.2)) {
                                        didSaveDrawingToJournal = true
                                    }
                                } catch {
                                    journalSaveError = error.localizedDescription
                                }
                            } label: {
                                Label(
                                    didSaveDrawingToJournal ? "Saved" : "Save to journal",
                                    systemImage: didSaveDrawingToJournal ? "checkmark" : "book.closed"
                                )
                                .font(.system(size: 14, weight: .semibold, design: .rounded))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 15)
                                .frame(height: 48)
                                .background(didSaveDrawingToJournal ? Color(red: 0.37, green: 0.56, blue: 0.48) : Color(red: 0.25, green: 0.42, blue: 0.37), in: Capsule())
                            }
                            .buttonStyle(.plain)
                            .disabled(didSaveDrawingToJournal)
                            .accessibilityHint(didSaveDrawingToJournal ? "This drawing is already in your journal." : "Saves this drawing in your journal.")

                            ShareLink(item: Image(uiImage: drawingShareImage), preview: SharePreview("My drawing", image: Image(uiImage: drawingShareImage))) {
                                Label("Share", systemImage: "square.and.arrow.up")
                                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 15)
                                    .frame(height: 48)
                                    .background(accentColor, in: Capsule())
                            }
                        }
                        .position(x: geo.size.width / 2, y: geo.size.height * 0.82)
                        .zIndex(11)
                    }
                } else if !isToolboxPreview && !postcardMode {
                    Button {
                        drawingShareImage = makeDrawingShareImage()
                        onDrawingFinished?()
                    } label: {
                        Image(systemName: "checkmark")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 48, height: 48)
                            .background(accentColor, in: Circle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Done")
                    .position(x: geo.size.width - 36, y: geo.safeAreaInsets.top + 24)
                    .transition(.opacity)
                    .zIndex(5)
                }

                if postcardMode && (!isFinishingPostcard || (isAddressZoomed && !isAddressEditingDone)) {
                    Button {
                        if isAddressZoomed {
                            finishAddressEditing()
                        } else {
                            finishPostcard(screenSize: geo.size, envelopeTargetY: geo.size.height * 0.76, envelopeWidth: envelopeWidth)
                        }
                    } label: {
                        Image(systemName: "checkmark")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 48, height: 48)
                            .background(accentColor, in: Circle())
                            .shadow(color: .black.opacity(0.18), radius: 8, y: 3)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Done")
                    .position(x: geo.size.width - 46, y: geo.safeAreaInsets.top + 72)
                    .zIndex(5)
                }
            }
            .coordinateSpace(name: "toolboxRows")
            .simultaneousGesture(postcardTransformGesture, isEnabled: postcardMode && !isFinishingPostcard)
            .onPreferenceChange(ControlRowFramesKey.self) { controlRowFrames = $0 }
            .statusBarHidden(true)
            .onAppear {
                guard isToolboxPreview else { return }
                withAnimation(.spring(response: 0.55, dampingFraction: 0.86)) {
                    isExpanded = true
                }
            }
            .allowsHitTesting(!isToolboxPreview)
            .disabled(isToolboxPreview)
            .onChange(of: isExpanded) { _, expanded in
                onExpandedChanged?(expanded)
            }
            .onChange(of: isDrawingEnabled) { _, enabled in
                if !enabled {
                    isExpanded = false
                    activeDrawingStroke = nil
                    cancelDrawingStartHaptic()
                }
            }
            .sheet(isPresented: $isShareSheetPresented, onDismiss: {
                letterShareImage = nil
                envelopeShareImage = nil
            }) {
                if let letterShareImage, let envelopeShareImage {
                    ActivityShareSheet(images: [letterShareImage, envelopeShareImage])
                }
            }
            .alert(
                "Couldn't save to journal",
                isPresented: Binding(
                    get: { journalSaveError != nil },
                    set: { if !$0 { journalSaveError = nil } }
                )
            ) {
                Button("OK", role: .cancel) {
                    journalSaveError = nil
                }
            } message: {
                Text(journalSaveError ?? "Please try again.")
            }
            .sensoryFeedback(.selection, trigger: selectedControlRow) { oldValue, newValue in
                oldValue != newValue && newValue != 3
            }
            .sensoryFeedback(.selection, trigger: paletteSelectionHapticTick)
            .sensoryFeedback(.selection, trigger: horizontalHapticTick)
            .sensoryFeedback(.selection, trigger: postcardRotation) { oldValue, newValue in
                let oldSnap = rotationSnapIndex(for: oldValue)
                let newSnap = rotationSnapIndex(for: newValue)
                return newSnap != nil && newSnap != oldSnap
            }
            .sensoryFeedback(.impact(weight: .light), trigger: drawingStartHapticTick)
            .sensoryFeedback(.impact(weight: .heavy), trigger: stampImpactTick)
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
                    isEnabled: isDrawingEnabled && !isExpanded && !isFinishingPostcard
                )
            .simultaneousGesture(
                addressDrawingGesture,
                isEnabled: postcardMode && isAddressZoomed && !isAddressEditingDone && !isExpanded
            )
            .simultaneousGesture(
                stampEnvelopeGesture,
                isEnabled: postcardMode && isStampingEnvelope && stampImpressions.isEmpty && !isStampToolVisible
            )
            .simultaneousGesture(
                DragGesture(minimumDistance: 8, coordinateSpace: .named("toolboxRows"))
                    .onChanged { value in
                        guard isExpanded, isToolboxInteractive else { return }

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
            .background {
                MultiFingerTapListener(onUndo: undoLastStroke, onRedo: redoLastStroke)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .ignoresSafeArea()
        .sheet(isPresented: $isShowingAppleColorPicker, onDismiss: finishCustomColorSelection) {
            AppleColorPicker(color: $newPaletteColor)
                .ignoresSafeArea()
        }
    }
    
    private func registerToolboxTap() {
        guard isToolboxInteractive else { return }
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

    private func finishPostcard(screenSize: CGSize, envelopeTargetY: CGFloat, envelopeWidth: CGFloat) {
        guard postcardMode, !isFinishingPostcard else { return }
        envelopeCenterY = screenSize.height + envelopeWidth
        isFinishingPostcard = true
        isExpanded = false
        activeDrawingStroke = nil
        cancelDrawingStartHaptic()
        pendingCustomColorTap?.cancel()
        pendingCustomColorTap = nil
        withAnimation(.spring(response: 0.65, dampingFraction: 0.82)) {
            postcardZoom = 1
            postcardRotation = .degrees(90)
            postcardFinishOffset = -screenSize.height * 0.24
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
            guard isFinishingPostcard else { return }
            isEnvelopePresented = true
            withAnimation(.spring(response: 0.8, dampingFraction: 0.82)) {
                envelopeCenterY = envelopeTargetY
                envelopeRotation = .degrees(90)
            }
        }
    }

    private var cardIntoEnvelopeGesture: some Gesture {
        DragGesture(minimumDistance: 4)
            .onChanged { value in
                postcardDragOffset = constrainedPostcardDragTranslation(value.translation)
            }
            .onEnded { value in
                let translation = constrainedPostcardDragTranslation(value.translation)
                postcardDragOffset = translation
                let screen = CGRect(origin: .zero, size: postcardScreenSize)
                let cardCenter = CGPoint(
                    x: screen.midX + translation.width,
                    y: screen.midY + postcardFinishOffset + translation.height
                )
                let envelopeCenter = CGPoint(x: screen.midX, y: envelopeDropCenterY)
                let hitWidth = min(screen.width - 12, 560) / 1.7 + screen.width * 0.35
                let hitHeight = min(screen.width - 12, 560) + screen.height * 0.12
                guard abs(cardCenter.x - envelopeCenter.x) < hitWidth / 2,
                      abs(cardCenter.y - envelopeCenter.y) < hitHeight / 2 else {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.78)) {
                        postcardDragOffset = .zero
                    }
                    return
                }

                withAnimation(.spring(response: 0.6, dampingFraction: 0.82)) {
                    isCardInsideEnvelope = true
                    postcardDragOffset = CGSize(width: 0, height: envelopeCenter.y - screen.midY - postcardFinishOffset)
                    envelopeCenterY = screen.midY
                    envelopeRotation = .zero
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) {
                    guard isCardInsideEnvelope, !isAddressEditingDone else { return }
                    withAnimation(.spring(response: 0.8, dampingFraction: 0.86)) {
                        isAddressZoomed = true
                    }
                }
            }
    }

    private func finishAddressEditing() {
        guard isAddressZoomed, !isAddressEditingDone else { return }
        cancelDrawingStartHaptic()
        activeAddressStroke = nil
        withAnimation(.easeOut(duration: 0.2)) {
            isExpanded = false
            isAddressEditingDone = true
            isAddressZoomed = false
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.85) {
            guard isAddressEditingDone else { return }
            isStampingEnvelope = true
        }
    }

    private func addressPointOnEnvelope(_ point: CGPoint) -> CGPoint {
        let scale: CGFloat = isAddressZoomed ? 1.5 : 1
        let envelopeWidth = min(postcardScreenSize.width - 12, 560)
        let centerX = postcardScreenSize.width / 2 - (isAddressZoomed ? envelopeWidth * 0.06 * scale : 0)
        let centerY = envelopeCenterY
        return CGPoint(
            x: (point.x - centerX) / scale + envelopeWidth / 2,
            y: (point.y - centerY) / scale + (envelopeWidth / 1.7) / 2
        )
    }

    private var stampEnvelopeGesture: some Gesture {
        SpatialTapGesture(coordinateSpace: .local)
            .onEnded { value in
                stampEnvelope(at: value.location)
            }
    }

    private func stampEnvelope(at point: CGPoint) {
        guard isStampingEnvelope, stampImpressions.isEmpty, !isStampToolVisible else { return }
        let width = min(postcardScreenSize.width - 12, 560)
        let height = width / 1.7
        let envelopeBounds = CGRect(
            x: postcardScreenSize.width / 2 - width / 2,
            y: envelopeCenterY - height / 2,
            width: width,
            height: height
        )
        guard envelopeBounds.contains(point) else { return }
        let safeBounds = envelopeBounds.inset(by: UIEdgeInsets(top: 42, left: 40, bottom: 70, right: 40))
        let contact = CGPoint(
            x: min(max(point.x, safeBounds.minX), safeBounds.maxX),
            y: min(max(point.y, safeBounds.minY), safeBounds.maxY)
        )

        stampContactPoint = contact
        stampToolPosition = CGPoint(x: contact.x, y: contact.y - 42)
        isStampToolPressed = false
        isStampToolVisible = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.02) {
            withAnimation(.easeIn(duration: 0.32)) {
                stampToolPosition = contact
            }
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.34) {
            guard isStampingEnvelope else { return }
            withAnimation(.spring(response: 0.12, dampingFraction: 0.48)) {
                isStampToolPressed = true
                stampToolPosition = stampContactPoint
            }
            stampImpressions.append(EnvelopeStampPlacement(center: stampContactPoint))
            dustBursts.append(StampDustPlacement(center: stampContactPoint, startedAt: Date()))
            stampImpactTick += 1
            let burstID = dustBursts.last?.id

            DispatchQueue.main.asyncAfter(deadline: .now() + 0.16) {
                withAnimation(.easeOut(duration: 0.18)) {
                    isStampToolPressed = false
                    stampToolPosition = CGPoint(x: stampContactPoint.x, y: stampContactPoint.y - 42)
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                    isStampToolVisible = false
                    withAnimation(.spring(response: 0.55, dampingFraction: 0.86)) {
                        isPostcardComplete = true
                    }
                }
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.55) {
                dustBursts.removeAll { $0.id == burstID }
            }
        }
    }

    @MainActor
    private func makeDrawingShareImage() -> UIImage? {
        let bounds = drawingCanvasBounds
        guard bounds.width > 0, bounds.height > 0 else { return nil }
        let renderer = ImageRenderer(content: DrawingShareArtwork(strokes: drawingStrokes, bounds: bounds))
        renderer.scale = 3
        renderer.isOpaque = true
        return renderer.uiImage
    }

    @MainActor
    private func shareCompletedEnvelope() {
        guard let images = makeCompletedEnvelopeImages() else { return }
        letterShareImage = images.letter
        envelopeShareImage = images.envelope
        isShareSheetPresented = true
    }

    @MainActor
    private func saveCompletedPostcardToJournal() {
        guard !didSavePostcardToJournal else { return }
        guard let images = makeCompletedEnvelopeImages() else {
            journalSaveError = "The postcard image could not be prepared."
            return
        }

        do {
            try JournalStore.shared.save(
                images: [
                    (image: images.letter, title: "Postcard"),
                    (image: images.envelope, title: "Envelope")
                ],
                source: .postcard
            )
            withAnimation(.easeInOut(duration: 0.2)) {
                didSavePostcardToJournal = true
            }
        } catch {
            journalSaveError = error.localizedDescription
        }
    }

    @MainActor
    private func makeCompletedEnvelopeImages() -> (letter: UIImage, envelope: UIImage)? {
        let envelopeWidth = min(postcardScreenSize.width - 12, 560)
        let cardWidth = min(postcardScreenSize.width - 80, 310)
        guard envelopeWidth > 0, cardWidth > 0 else { return nil }

        let cardRenderer = ImageRenderer(content: PostcardArtworkView(
            strokes: drawingStrokes,
            activeStroke: nil,
            width: cardWidth,
            height: cardWidth / 1.48
        ))
        cardRenderer.scale = 3
        cardRenderer.isOpaque = true

        let envelopeHeight = envelopeWidth / 1.7
        let envelopeOrigin = CGPoint(
            x: (postcardScreenSize.width - envelopeWidth) / 2,
            y: envelopeCenterY - envelopeHeight / 2
        )
        let stampCenters = stampImpressions.map { impression in
            CGPoint(
                x: impression.center.x - envelopeOrigin.x,
                y: impression.center.y - envelopeOrigin.y
            )
        }
        let envelopeRenderer = ImageRenderer(content: EnvelopeShareArtwork(
            strokes: addressStrokes,
            stampCenters: stampCenters,
            width: envelopeWidth,
            height: envelopeHeight
        ))
        envelopeRenderer.scale = 3
        envelopeRenderer.isOpaque = true

        guard let letterImage = cardRenderer.uiImage,
              let envelopeImage = envelopeRenderer.uiImage else { return nil }
        return (letterImage, envelopeImage)
    }

    private var isToolboxInteractive: Bool {
        isDrawingEnabled && (!isFinishingPostcard || (isAddressZoomed && !isAddressEditingDone))
    }

    private func addressDrawingViewport(in size: CGSize) -> CGRect {
        let envelopeWidth = min(size.width - 12, 560)
        let zoomedHeight = (envelopeWidth / 1.7) * 1.5
        let minY = max(0, (size.height - zoomedHeight) / 2)
        let maxY = min(size.height, (size.height + zoomedHeight) / 2)
        return CGRect(x: 0, y: minY, width: size.width, height: maxY - minY)
    }

    private var addressDrawingGesture: some Gesture {
        LongPressGesture(minimumDuration: 0.4, maximumDistance: 20)
            .sequenced(before: DragGesture(minimumDistance: 0, coordinateSpace: .local))
            .onChanged { value in
                guard isAddressZoomed, !isAddressEditingDone, !isExpanded else { return }
                if case .first(true) = value {
                    scheduleDrawingStartHaptic()
                    return
                }
                if case .first(false) = value {
                    cancelDrawingStartHaptic()
                    return
                }
                guard case .second(true, let drag?) = value,
                      addressDrawingViewport(in: postcardScreenSize).contains(drag.startLocation) else { return }

                if activeAddressStroke == nil {
                    activeAddressStroke = DrawingStroke(
                        points: [addressPointOnEnvelope(drag.startLocation)],
                        color: selectedBrushColor,
                        lineWidth: CGFloat(BrushThickeness) / 1.5,
                        opacity: BrushOpacity
                    )
                }

                guard var stroke = activeAddressStroke else { return }
                let point = addressPointOnEnvelope(drag.location)
                if stroke.points.last != point {
                    stroke.points.append(point)
                    activeAddressStroke = stroke
                }
            }
            .onEnded { value in
                cancelDrawingStartHaptic()
                defer { activeAddressStroke = nil }
                guard isAddressZoomed, !isAddressEditingDone, !isExpanded,
                      case .second(true, let drag?) = value,
                      addressDrawingViewport(in: postcardScreenSize).contains(drag.startLocation),
                      var stroke = activeAddressStroke else { return }

                let point = addressPointOnEnvelope(drag.location)
                if stroke.points.last != point {
                    stroke.points.append(point)
                }
                addressStrokes.append(stroke)
                redoAddressStrokes.removeAll()
            }
    }

    private func constrainedPostcardDragTranslation(_ translation: CGSize) -> CGSize {
        let screen = CGRect(origin: .zero, size: postcardScreenSize)
        let cardWidth = min(screen.width - 80, 310)
        let cardHeight = cardWidth / 1.48
        let envelopeWidth = min(screen.width - 12, 560)
        let envelopeHeight = envelopeWidth / 1.7
        let proposedCenterY = screen.midY + postcardFinishOffset + translation.height
        let envelopeHalfHeight = envelopeWidth / 2
        let cardHalfHeight = cardWidth / 2
        let isTouchingEnvelope = proposedCenterY + cardHalfHeight >= envelopeDropCenterY - envelopeHalfHeight
            && proposedCenterY - cardHalfHeight <= envelopeDropCenterY + envelopeHalfHeight

        guard isTouchingEnvelope else { return translation }

        let horizontalTravel = max(0, (envelopeHeight - cardHeight) / 2)
        let proposedCenterX = screen.midX + translation.width
        let constrainedCenterX = min(
            max(proposedCenterX, screen.midX - horizontalTravel),
            screen.midX + horizontalTravel
        )
        return CGSize(width: constrainedCenterX - screen.midX, height: translation.height)
    }

    private var isCardOverlappingEnvelope: Bool {
        guard isEnvelopePresented else { return false }

        let screen = CGRect(origin: .zero, size: postcardScreenSize)
        let cardWidth = min(screen.width - 80, 310)
        let cardHeight = cardWidth / 1.48
        let envelopeWidth = min(screen.width - 12, 560)
        let envelopeHeight = envelopeWidth / 1.7
        let cardCenter = CGPoint(
            x: screen.midX + postcardDragOffset.width,
            y: screen.midY + postcardFinishOffset + postcardDragOffset.height
        )
        let cardBounds = CGRect(
            x: cardCenter.x - cardHeight / 2,
            y: cardCenter.y - cardWidth / 2,
            width: cardHeight,
            height: cardWidth
        )
        let envelopeBounds = CGRect(
            x: screen.midX - envelopeHeight / 2,
            y: envelopeDropCenterY - envelopeWidth / 2,
            width: envelopeHeight,
            height: envelopeWidth
        )
        return cardBounds.intersects(envelopeBounds)
    }

    private func updatePostcardDrawingBounds(cardCenter: CGPoint, width: CGFloat, height: CGFloat) {
        postcardDrawingBounds = CGRect(
            x: cardCenter.x - width / 2,
            y: cardCenter.y - height / 2,
            width: width,
            height: height
        )
    }

    private var effectivePostcardZoom: CGFloat {
        clampedPostcardZoom(postcardZoom)
    }

    private func clampedPostcardZoom(_ zoom: CGFloat) -> CGFloat {
        guard zoom.isFinite else { return 1 }
        return min(max(zoom, 1), 4)
    }

    private var effectivePostcardRotation: Angle {
        snappedRotation(postcardRotation)
    }

    private func snappedRotation(_ angle: Angle) -> Angle {
        let quarterTurn = Double.pi / 2
        let nearestSnap = (angle.radians / quarterTurn).rounded() * quarterTurn
        let snapThreshold = Angle(degrees: 5).radians
        return abs(angle.radians - nearestSnap) <= snapThreshold
            ? .radians(nearestSnap)
            : angle
    }

    private func rotationSnapIndex(for angle: Angle) -> Int? {
        guard angle.radians.isFinite else { return nil }
        let quarterTurn = Double.pi / 2
        let snapNumber = (angle.radians / quarterTurn).rounded()
        let nearestSnap = snapNumber * quarterTurn
        guard abs(angle.radians - nearestSnap) <= Angle(degrees: 5).radians else {
            return nil
        }
        return Int(snapNumber)
    }

    private var postcardTransformGesture: some Gesture {
        MagnifyGesture()
            .simultaneously(with: RotationGesture(minimumAngleDelta: .zero))
            .onChanged { value in
                guard value.first != nil || value.second != nil else { return }
                lastCardTransformDate = Date()
                if !isTransformingCard {
                    isTransformingCard = true
                    activeDrawingStroke = nil
                    cancelDrawingStartHaptic()
                }

                if let magnification = value.first {
                    if !isPinchingCard {
                        postcardZoomGestureStart = postcardZoom
                        isPinchingCard = true
                    }
                    let scale = magnification.magnification
                    if scale.isFinite, scale > 0 {
                        postcardZoom = clampedPostcardZoom(postcardZoomGestureStart * scale)
                    }
                } else {
                    isPinchingCard = false
                }

                if let rotation = value.second {
                    if !isRotatingCard {
                        postcardRotationGestureStart = postcardRotation
                        isRotatingCard = true
                    }
                    if rotation.radians.isFinite {
                        postcardRotation = snappedRotation(postcardRotationGestureStart + rotation)
                    }
                } else {
                    isRotatingCard = false
                }
            }
            .onEnded { _ in
                isPinchingCard = false
                isRotatingCard = false
                isTransformingCard = false
            }
    }

    private func canDraw(from point: CGPoint) -> Bool {
        guard postcardMode else { return drawingCanvasBounds.contains(point) }
        let localPoint = drawingPoint(for: point)
        return CGRect(origin: .zero, size: postcardDrawingBounds.size).contains(localPoint)
    }

    private func normalDrawingCanvasBounds(for size: CGSize) -> CGRect {
        let width = min(max(size.width - 36, 0), 560)
        let top = size.height * 0.28
        let height = max(0, min(size.height * 0.62, size.height - top - 20))
        return CGRect(
            x: (size.width - width) / 2,
            y: top,
            width: width,
            height: height
        )
    }

    private func drawingPoint(for point: CGPoint) -> CGPoint {
        guard postcardMode else { return point }
        let zoom = effectivePostcardZoom
        let offsetX = point.x - postcardDrawingBounds.midX
        let offsetY = point.y - postcardDrawingBounds.midY
        let angle = effectivePostcardRotation.radians
        let localX = cos(angle) * offsetX + sin(angle) * offsetY
        let localY = -sin(angle) * offsetX + cos(angle) * offsetY
        return CGPoint(
            x: localX / zoom + postcardDrawingBounds.width / 2,
            y: localY / zoom + postcardDrawingBounds.height / 2
        )
    }

    private func undoLastStroke() {
        guard isDrawingEnabled, !isDrawingFinalized, !isExpanded else { return }
        guard Date().timeIntervalSince(lastCardTransformDate) > 0.35 else {
            showUndoRedoStatus(.nothingToUndo)
            return
        }
        if isFinishingPostcard && !isAddressEditingDone {
            guard let stroke = addressStrokes.popLast() else {
                showUndoRedoStatus(.nothingToUndo)
                return
            }
            redoAddressStrokes.append(stroke)
            activeAddressStroke = nil
            showUndoRedoStatus(.undone)
            return
        }
        guard let stroke = drawingStrokes.popLast() else {
            showUndoRedoStatus(.nothingToUndo)
            return
        }
        redoStrokes.append(stroke)
        activeDrawingStroke = nil
        showUndoRedoStatus(.undone)
    }

    private func redoLastStroke() {
        guard isDrawingEnabled, !isDrawingFinalized, !isExpanded else { return }
        guard Date().timeIntervalSince(lastCardTransformDate) > 0.35 else {
            showUndoRedoStatus(.nothingToRedo)
            return
        }
        if isFinishingPostcard && !isAddressEditingDone {
            guard let stroke = redoAddressStrokes.popLast() else {
                showUndoRedoStatus(.nothingToRedo)
                return
            }
            addressStrokes.append(stroke)
            activeAddressStroke = nil
            showUndoRedoStatus(.redone)
            return
        }
        guard let stroke = redoStrokes.popLast() else {
            showUndoRedoStatus(.nothingToRedo)
            return
        }
        drawingStrokes.append(stroke)
        activeDrawingStroke = nil
        showUndoRedoStatus(.redone)
    }

    private func showUndoRedoStatus(_ status: UndoRedoStatus) {
        guard isToolboxInteractive, !isExpanded else { return }
        undoRedoStatusTask?.cancel()
        withAnimation(.spring(response: 0.25, dampingFraction: 0.82)) {
            undoRedoStatus = status
        }
        undoRedoStatusTask = Task { @MainActor in
            do {
                try await Task.sleep(nanoseconds: 1_500_000_000)
            } catch {
                return
            }
            guard !Task.isCancelled else { return }
            withAnimation(.easeOut(duration: 0.2)) {
                undoRedoStatus = nil
            }
            undoRedoStatusTask = nil
        }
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
                guard !postcardMode || (canDraw(from: drag.startLocation) && activeDrawingStroke != nil) else { return }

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
                redoStrokes.removeAll()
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

private struct MultiFingerTapListener: UIViewRepresentable {
    let onUndo: () -> Void
    let onRedo: () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onUndo: onUndo, onRedo: onRedo)
    }

    func makeUIView(context: Context) -> ListenerView {
        let view = ListenerView()
        view.onWindowChange = { [weak coordinator = context.coordinator] window in
            coordinator?.install(on: window)
        }
        return view
    }

    func updateUIView(_ view: ListenerView, context: Context) {
        context.coordinator.onUndo = onUndo
        context.coordinator.onRedo = onRedo
        context.coordinator.install(on: view.window)
        view.onWindowChange = { [weak coordinator = context.coordinator] window in
            coordinator?.install(on: window)
        }
    }

    static func dismantleUIView(_ view: ListenerView, coordinator: Coordinator) {
        coordinator.uninstall()
    }

    final class ListenerView: UIView {
        var onWindowChange: ((UIWindow?) -> Void)?

        override func didMoveToWindow() {
            super.didMoveToWindow()
            onWindowChange?(window)
        }

        override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
            false
        }
    }

    @MainActor
    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        var onUndo: () -> Void
        var onRedo: () -> Void
        private weak var attachedWindow: UIWindow?
        private var undoRecognizer: UITapGestureRecognizer?
        private var redoRecognizer: UITapGestureRecognizer?

        init(onUndo: @escaping () -> Void, onRedo: @escaping () -> Void) {
            self.onUndo = onUndo
            self.onRedo = onRedo
        }

        func install(on window: UIWindow?) {
            guard let window, attachedWindow !== window else { return }
            uninstall()

            let undo = UITapGestureRecognizer(target: self, action: #selector(undoTapped))
            undo.numberOfTouchesRequired = 2
            undo.cancelsTouchesInView = false
            undo.delaysTouchesBegan = false
            undo.delegate = self

            let redo = UITapGestureRecognizer(target: self, action: #selector(redoTapped))
            redo.numberOfTouchesRequired = 3
            redo.cancelsTouchesInView = false
            redo.delaysTouchesBegan = false
            redo.delegate = self

            window.addGestureRecognizer(undo)
            window.addGestureRecognizer(redo)
            undoRecognizer = undo
            redoRecognizer = redo
            attachedWindow = window
        }

        func uninstall() {
            if let undoRecognizer {
                attachedWindow?.removeGestureRecognizer(undoRecognizer)
            }
            if let redoRecognizer {
                attachedWindow?.removeGestureRecognizer(redoRecognizer)
            }
            undoRecognizer = nil
            redoRecognizer = nil
            attachedWindow = nil
        }

        @objc private func undoTapped() {
            onUndo()
        }

        @objc private func redoTapped() {
            onRedo()
        }

        func gestureRecognizer(
            _ gestureRecognizer: UIGestureRecognizer,
            shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer
        ) -> Bool {
            true
        }
    }
}

private struct DrawingShareArtwork: View {
    let strokes: [DrawingStroke]
    let bounds: CGRect

    var body: some View {
        Canvas { context, _ in
            context.fill(Path(CGRect(origin: .zero, size: bounds.size)), with: .color(.white))
            context.translateBy(x: -bounds.minX, y: -bounds.minY)
            context.clip(to: RoundedRectangle(cornerRadius: 22, style: .continuous).path(in: bounds))
            for stroke in strokes {
                guard let firstPoint = stroke.points.first else { continue }
                let color = stroke.color.opacity(stroke.opacity)
                if stroke.points.count == 1 {
                    let rect = CGRect(x: firstPoint.x - stroke.lineWidth / 2, y: firstPoint.y - stroke.lineWidth / 2, width: stroke.lineWidth, height: stroke.lineWidth)
                    context.fill(Path(ellipseIn: rect), with: .color(color))
                } else {
                    var path = Path()
                    path.move(to: firstPoint)
                    for point in stroke.points.dropFirst() { path.addLine(to: point) }
                    context.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: stroke.lineWidth, lineCap: .round, lineJoin: .round))
                }
            }
        }
        .frame(width: bounds.width, height: bounds.height)
        .background(.white)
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
                .fill(Color(red: 0.77, green: 0.67, blue: 0.52))

            EnvelopeBackSeams()
                .stroke(Color(red: 0.61, green: 0.51, blue: 0.39).opacity(0.5), lineWidth: 1)

            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color.white.opacity(0.55), lineWidth: 1)
                .padding(1)
        }
        .shadow(color: .black.opacity(0.2), radius: 16, y: 11)
    }
}

private struct PostcardEnvelopeFront: View {
    let isClosed: Bool

    var body: some View {
        GeometryReader { geometry in
            let size = geometry.size
            let seam = Color(red: 0.62, green: 0.51, blue: 0.38).opacity(0.48)

            ZStack(alignment: .top) {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Color(red: 0.91, green: 0.81, blue: 0.64))

                EnvelopePocketShape()
                    .fill(LinearGradient(
                        colors: [Color(red: 0.96, green: 0.89, blue: 0.76), Color(red: 0.89, green: 0.79, blue: 0.62)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ))

                EnvelopePocketSeams()
                    .stroke(seam, style: StrokeStyle(lineWidth: 1.2, lineCap: .round, lineJoin: .round))

                // A small paper seal gives the flap a clear closing point.
                Circle()
                    .fill(Color(red: 0.69, green: 0.36, blue: 0.28))
                    .frame(width: 15, height: 15)
                    .overlay(Circle().stroke(Color.white.opacity(0.55), lineWidth: 1))
                    .position(x: size.width / 2, y: size.height * 0.365)
                    .opacity(isClosed ? 1 : 0)
                    .zIndex(2)

                EnvelopeFlapShape()
                    .fill(LinearGradient(
                        colors: [Color(red: 0.98, green: 0.92, blue: 0.81), Color(red: 0.91, green: 0.81, blue: 0.65)],
                        startPoint: .top,
                        endPoint: .bottom
                    ))
                    .overlay {
                        EnvelopeFlapShape()
                            .stroke(seam, lineWidth: 1.2)
                    }
                    .frame(height: size.height * 0.48)
                    .rotation3DEffect(
                        .degrees(isClosed ? 0 : 180),
                        axis: (x: 1, y: 0, z: 0),
                        anchor: .top,
                        perspective: 0.55
                    )
                    .animation(.spring(response: 0.62, dampingFraction: 0.76), value: isClosed)
                    .zIndex(isClosed ? 3 : 1)
            }
            .overlay {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(Color(red: 0.62, green: 0.51, blue: 0.38).opacity(0.45), lineWidth: 1)
                    .allowsHitTesting(false)
            }
        }
        .allowsHitTesting(false)
    }
}

private struct EnvelopeBackSeams: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX + 1, y: rect.height * 0.34))
        path.addLine(to: CGPoint(x: rect.midX, y: rect.height * 0.67))
        path.addLine(to: CGPoint(x: rect.maxX - 1, y: rect.height * 0.34))
        return path
    }
}

private struct EnvelopePocketSeams: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.height * 0.34))
        path.addLine(to: CGPoint(x: rect.midX, y: rect.height * 0.70))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.height * 0.34))
        path.move(to: CGPoint(x: rect.minX, y: rect.height * 0.34))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY - 16))
        path.move(to: CGPoint(x: rect.maxX, y: rect.height * 0.34))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - 16))
        return path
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
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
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

private struct AnimatedSquiggleLine: View {
    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
            let phase = timeline.date.timeIntervalSinceReferenceDate * 4

            Canvas { context, size in
                var path = Path()
                for step in 0...24 {
                    let progress = CGFloat(step) / 24
                    let point = CGPoint(
                        x: size.width * progress,
                        y: size.height / 2 + sin(Double(progress) * .pi * 4 + phase) * size.height * 0.18
                    )
                    if step == 0 {
                        path.move(to: point)
                    } else {
                        path.addLine(to: point)
                    }
                }

                context.stroke(
                    path,
                    with: .color(Color(red: 0.12, green: 0.28, blue: 0.53).opacity(0.78)),
                    style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round)
                )
            }
        }
    }
}

private enum UndoRedoStatus: Equatable {
    case undone
    case redone
    case nothingToUndo
    case nothingToRedo

    var title: String {
        isUndo ? "Undo" : "Redo"
    }

    var systemImage: String {
        switch self {
        case .undone, .nothingToUndo: "arrow.uturn.backward"
        case .redone, .nothingToRedo: "arrow.uturn.forward"
        }
    }

    var isUndo: Bool {
        switch self {
        case .undone, .nothingToUndo: true
        case .redone, .nothingToRedo: false
        }
    }
}

private struct EnvelopeStampPlacement: Identifiable {
    let id = UUID()
    let center: CGPoint
}

private struct StampDustPlacement: Identifiable {
    let id = UUID()
    let center: CGPoint
    let startedAt: Date
}

private struct EnvelopeShareArtwork: View {
    let strokes: [DrawingStroke]
    let stampCenters: [CGPoint]
    let width: CGFloat
    let height: CGFloat

    var body: some View {
        ZStack {
            AirmailEnvelopeArtwork()

            Canvas { context, _ in
                for stroke in strokes {
                    draw(stroke, in: &context)
                }
            }

            ForEach(stampCenters.indices, id: \.self) { index in
                PostalStampImprint()
                    .position(stampCenters[index])
            }
        }
        .frame(width: width, height: height)
        .background(Color.white)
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

private struct ActivityShareSheet: UIViewControllerRepresentable {
    let images: [UIImage]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        let items = [
            ArtworkShareItemSource(image: images[0], name: "Artin Letter", identifier: "letter"),
            ArtworkShareItemSource(image: images[1], name: "Artin Envelope", identifier: "envelope")
        ]
        let saveToPhotos = SaveArtworkToPhotosActivity()
        return UIActivityViewController(activityItems: items, applicationActivities: [saveToPhotos])
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}

private final class ArtworkShareItemSource: NSObject, UIActivityItemSource {
    private let image: UIImage
    private let name: String
    private let identifier: String

    init(image: UIImage, name: String, identifier: String) {
        self.image = image
        self.name = name
        self.identifier = identifier
    }

    func activityViewControllerPlaceholderItem(_ activityViewController: UIActivityViewController) -> Any {
        image
    }

    func activityViewController(
        _ activityViewController: UIActivityViewController,
        itemForActivityType activityType: UIActivity.ActivityType?
    ) -> Any? {
        image
    }

    func activityViewController(
        _ activityViewController: UIActivityViewController,
        subjectForActivityType activityType: UIActivity.ActivityType?
    ) -> String {
        name
    }

    func activityViewController(
        _ activityViewController: UIActivityViewController,
        dataTypeIdentifierForActivityType activityType: UIActivity.ActivityType?
    ) -> String {
        UTType.png.identifier
    }

    func activityViewControllerLinkMetadata(_ activityViewController: UIActivityViewController) -> LPLinkMetadata? {
        guard let url = URL(string: "artin://share/\(identifier)") else { return nil }
        let metadata = LPLinkMetadata()
        metadata.originalURL = url
        metadata.url = url
        metadata.title = name
        metadata.imageProvider = NSItemProvider(object: image)
        metadata.iconProvider = NSItemProvider(object: UIImage(named: "Artin") ?? image)
        return metadata
    }
}

private final class SaveArtworkToPhotosActivity: UIActivity {
    private var images: [UIImage] = []

    override var activityTitle: String? { "Save Images to Photos" }
    override var activityImage: UIImage? { UIImage(systemName: "photo.badge.arrow.down") }
    override var activityType: UIActivity.ActivityType? {
        UIActivity.ActivityType("com.artin.save-letter-and-envelope-to-photos")
    }

    override func canPerform(withActivityItems activityItems: [Any]) -> Bool {
        activityItems.compactMap { $0 as? UIImage }.count >= 2
    }

    override func prepare(withActivityItems activityItems: [Any]) {
        images = activityItems.compactMap { $0 as? UIImage }
    }

    override func perform() {
        guard images.count >= 2 else {
            activityDidFinish(false)
            return
        }

        PHPhotoLibrary.requestAuthorization(for: .addOnly) { [weak self] status in
            guard let self else { return }
            guard status == .authorized else {
                DispatchQueue.main.async { self.activityDidFinish(false) }
                return
            }

            PHPhotoLibrary.shared().performChanges {
                for image in self.images {
                    PHAssetChangeRequest.creationRequestForAsset(from: image)
                }
            } completionHandler: { success, _ in
                DispatchQueue.main.async { self.activityDidFinish(success) }
            }
        }
    }
}

private struct PostalStampImprint: View {
    var body: some View {
        Image("Artin Stamp")
            .resizable()
            .scaledToFit()
            .frame(width: 78, height: 78)
            .opacity(0.88)
        .rotationEffect(.degrees(-4))
        .allowsHitTesting(false)
    }
}

private struct StampDustBurst: View {
    let startedAt: Date

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
            let progress = min(max(timeline.date.timeIntervalSince(startedAt) / 0.48, 0), 1)
            Canvas { context, size in
                let center = CGPoint(x: size.width / 2, y: size.height / 2)
                for particle in 0..<12 {
                    let angle = Double(particle) * (.pi * 2 / 12)
                    let distance = 8 + CGFloat(progress) * CGFloat(18 + (particle % 4) * 3)
                    let point = CGPoint(
                        x: center.x + CGFloat(cos(angle)) * distance,
                        y: center.y + CGFloat(sin(angle)) * distance
                    )
                    let diameter = CGFloat(2 + particle % 3) * (1 - CGFloat(progress) * 0.45)
                    let rect = CGRect(x: point.x - diameter / 2, y: point.y - diameter / 2, width: diameter, height: diameter)
                    context.fill(Path(ellipseIn: rect), with: .color(Color(red: 0.76, green: 0.68, blue: 0.52).opacity(1 - progress)))
                }
            }
            .frame(width: 70, height: 70)
        }
        .allowsHitTesting(false)
    }
}

#Preview {
    DynamicIslandTest()
}
