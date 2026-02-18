# WobitechDeliveryAssessment
This repo contains Wobitech iOS Delivery Tracking App assessment

## Overview
DeliveryTrackingApp is an iOS 17+ SwiftUI assignment app with two screens:
1. `Order List`: displays mocked orders, supports status filters, and handles loading/empty/error/content.
2. `Order Details`: shows the current order status and applies scripted status updates over time.

The project is intentionally backend-free. Data is mocked with deterministic async behavior to prioritize explicit state handling and testability.

## Architecture & Data Flow
Architecture style: **MVVM + Repository + protocol-driven DI**.

Layer boundaries:
1. Presentation (`Features/*View`, `*ViewModel`): rendering + orchestration.
2. Domain (`Domain/Models`, `Domain/Rules`, `Domain/Protocols`): business types/rules.
3. Data (`Data/Mock`, `Data/Mappers`, `Data/Repositories`): mock scenarios, mapping, repository impl.
4. Composition root (`DeliveryTrackingAppApp`, `AppFactory`): dependency wiring.

Data flow:
1. View triggers ViewModel intents (`onAppear`, `retryTapped`, `filterChanged`).
2. ViewModel calls `OrdersRepository`.
3. Repository fetches DTOs or update streams from mock source, maps into domain models.
4. ViewModel transforms domain into UI view data and updates explicit state enums.
5. View renders from explicit state only.

Property/concurrency choices (and why):
1. `@MainActor` on ViewModels: serializes UI state mutations safely.
2. `@Observable` ViewModels + `@Bindable` where needed: modern Observation with low boilerplate.
3. `@State` for ViewModel ownership in root screens: stable lifetime across redraws.
4. `@ObservationIgnored` for dependencies/tasks: avoid re-renders from non-UI fields.
5. `actor` for mock data source: deterministic thread-safe scripted behavior.
6. `AsyncThrowingStream<OrderStatus, Error>` for updates: explicit finish/failure semantics.
7. Structured concurrency (`Task`, cancellation, `Clock` delay abstraction): predictable async flow and test control.



## Domain vs UI Models
Domain models are stable business contracts:
1. `Order`
2. `OrderStatus`
3. `AppError`
4. `OrderStatusTransitionValidator`

UI models are view-focused projections:
1. `OrderRowViewData` (list row rendering)
2. `OrderDetailsViewData` (details rendering + status history)

This split prevents UI coupling to raw DTO or backend shape. If an API changes, mapping and repository code are the main impact points, while most presentation logic remains unchanged.

## State Modeling
State is explicit and test-first, not inferred from UI flags:
1. `LoadState<Value>` for loading/loaded/empty/failed.
2. `OrderDetailsUpdateState` for update lifecycle (`idle`, `updating`, `completed`, `failed`).

Status transition rules are centralized in `OrderStatusTransitionValidator`:
1. `pending -> inTransit -> delivered`
2. same-state replay is allowed
3. backward transitions are rejected



## Testing Strategy
Testing focus is on behavior and state transitions, not broad coverage.

Unit tests:
1. Domain: `OrderStatusTransitionValidatorTests`
2. Data source: `MockOrdersDataSourceTests`
3. Repository: `DefaultOrdersRepositoryTests`
4. ViewModels:
   - `OrderListViewModelTests`
   - `OrderDetailsViewModelTests`
5. UI smoke: `DeliveryTrackingAppUITests.test_errorRetryThenLoaded_smoke`

Scenarios covered intentionally:
1. Loading -> success
2. Loading -> empty
3. Loading -> failure
4. Error -> retry -> success
5. Ordered details status progression over time
6. Details stream failure handling
7. Mock data source success/failure/delays
8. Transition rule enforcement
9. UI retry recovery path

Determinism techniques:
1. No real networking.
2. Scripted in-memory scenarios.
3. Injected delay provider (`ImmediateDelayProvider`) for async tests.
4. Fixed timestamps and controlled streams in ViewModel tests.

Intentionally not tested (timeboxed):
1. Snapshot testing/visual diffs.
2. Full end-to-end matrix across many devices.
3. Performance benchmarking beyond default launch test template.

## Trade-offs Due to Time
1. No offline/persistence layer.
2. English-only strings (no localization pipeline).
3. No analytics/telemetry backend.
4. No feature-flag system.
5. UI smoke is minimal (single high-signal path) instead of a full UI suite.

## Safe Evolution (adding CANCELLED status)
If `CANCELLED` is introduced, change points are explicit:
1. Add `.cancelled` to `OrderStatus`.
2. Update transition validator rules/table.
3. Update filter model/UI labels (`OrderListFilter` + list filter UI).
4. Update status badge color/label mapping (`StatusBadgeView`).
5. Add/adjust mock scenarios and DTO mapping for the new raw status.
6. Update affected tests first; failing tests indicate remaining integration points.



## How to Run App
1. Open `/Users/admin/Desktop/Dev Projects/GitHub/DeliveryTrackingApp/DeliveryTrackingApp.xcodeproj` in Xcode.
2. Select scheme `DeliveryTrackingApp`.
3. Choose an iOS 17+ simulator (example: `iPhone 16 (iOS 18.6)`).
4. Run.


If your installed simulator differs, replace `name`/`OS` with available runtime values.

## Future Improvements
1. Offline support with cache + reconciliation strategy.
2. Stronger error taxonomy and user-facing recovery actions.
3. CI automation (build/test PR gating).
4. Better performance instrumentation and startup metrics.
5. Accessibility hardening (dynamic type auditing, VoiceOver flows, contrast checks).
6. Localization and formatting abstraction.

## Thought Exercise: Real-time Driver Tracking on Map
Approach:
1. Add a `DriverTrackingRepository` protocol that exposes location updates as `AsyncStream<DriverLocation>`.
2. Keep map SDK behind a thin adapter (`MapRendering` protocol).
3. ViewModel consumes domain-level coordinates/routes, not SDK types.
4. Map view layer translates domain models to SDK annotations/overlays.

Testability strategy:
1. Unit test tracking ViewModel with mocked location streams.
2. Use fake map adapter in UI-level tests to verify rendered intents (pins/route updates) without loading a real SDK.
3. Keep SDK lifecycle and permission handling isolated in infrastructure adapters.

##
