import Foundation
import CoreBluetooth
import Darwin

private struct AutoSchedule {
    var mode: UInt8
    var startHourBcd: UInt8
    var startMinuteBcd: UInt8
    var endHourBcd: UInt8
    var endMinuteBcd: UInt8
    var weekMask: UInt8
    var intervalMinutes: UInt16
    var dataType: UInt8
}

enum SimulatorMode: String {
    case legacy
    case demo
    case qa
    case stress
}

enum SleepFrameMode: String {
    case legacy
    case android
}

private struct SimulatorConfig {
    var mode: SimulatorMode
    var deterministic: Bool
    var realismEnabled: Bool
    var bleInstability: Bool
    var bleLossRate: Double
    var bleMinLatencyMs: Int
    var bleMaxLatencyMs: Int
    var bleThrottleMs: Int
    var clockDriftPpm: Double
    var batteryDrainPerHour: Double
    var batteryPpgDrainPerHour: Double
    var batteryBleDrainPerHour: Double
    var batteryHistoryDrain: Double
    var ppgArtifactRate: Double
    var ppgMissingSampleRate: Double
    var maxHistoryRecords: Int
    var maxSleepUnits: Int
    var sleepFrameMode: SleepFrameMode
    var glucoseEnabled: Bool
    var menstrualEnabled: Bool
    var moodEnabled: Bool

    static func legacy() -> SimulatorConfig {
        SimulatorConfig(
            mode: .legacy,
            deterministic: true,
            realismEnabled: false,
            bleInstability: false,
            bleLossRate: 0.0,
            bleMinLatencyMs: 0,
            bleMaxLatencyMs: 0,
            bleThrottleMs: 0,
            clockDriftPpm: 0.0,
            batteryDrainPerHour: 0.0,
            batteryPpgDrainPerHour: 0.0,
            batteryBleDrainPerHour: 0.0,
            batteryHistoryDrain: 0.0,
            ppgArtifactRate: 0.0,
            ppgMissingSampleRate: 0.0,
            maxHistoryRecords: 200,
            maxSleepUnits: 119,
            sleepFrameMode: .legacy,
            glucoseEnabled: false,
            menstrualEnabled: false,
            moodEnabled: false
        )
    }

    static func demo() -> SimulatorConfig {
        SimulatorConfig(
            mode: .demo,
            deterministic: false,
            realismEnabled: true,
            bleInstability: true,
            bleLossRate: 0.015,
            bleMinLatencyMs: 40,
            bleMaxLatencyMs: 180,
            bleThrottleMs: 25,
            clockDriftPpm: 20.0,
            batteryDrainPerHour: 0.52,
            batteryPpgDrainPerHour: 0.18,
            batteryBleDrainPerHour: 0.08,
            batteryHistoryDrain: 0.02,
            ppgArtifactRate: 0.05,
            ppgMissingSampleRate: 0.02,
            maxHistoryRecords: 255,
            maxSleepUnits: 119,
            sleepFrameMode: .legacy,
            glucoseEnabled: true,
            menstrualEnabled: false,
            moodEnabled: true
        )
    }

    static func qa() -> SimulatorConfig {
        SimulatorConfig(
            mode: .qa,
            deterministic: true,
            realismEnabled: true,
            bleInstability: false,
            bleLossRate: 0.0,
            bleMinLatencyMs: 20,
            bleMaxLatencyMs: 70,
            bleThrottleMs: 15,
            clockDriftPpm: 8.0,
            batteryDrainPerHour: 0.46,
            batteryPpgDrainPerHour: 0.16,
            batteryBleDrainPerHour: 0.06,
            batteryHistoryDrain: 0.02,
            ppgArtifactRate: 0.03,
            ppgMissingSampleRate: 0.01,
            maxHistoryRecords: 255,
            maxSleepUnits: 119,
            sleepFrameMode: .legacy,
            glucoseEnabled: true,
            menstrualEnabled: false,
            moodEnabled: true
        )
    }

    static func stress() -> SimulatorConfig {
        SimulatorConfig(
            mode: .stress,
            deterministic: false,
            realismEnabled: true,
            bleInstability: true,
            bleLossRate: 0.1,
            bleMinLatencyMs: 200,
            bleMaxLatencyMs: 650,
            bleThrottleMs: 120,
            clockDriftPpm: 40.0,
            batteryDrainPerHour: 1.1,
            batteryPpgDrainPerHour: 0.35,
            batteryBleDrainPerHour: 0.2,
            batteryHistoryDrain: 0.06,
            ppgArtifactRate: 0.15,
            ppgMissingSampleRate: 0.08,
            maxHistoryRecords: 255,
            maxSleepUnits: 119,
            sleepFrameMode: .legacy,
            glucoseEnabled: true,
            menstrualEnabled: true,
            moodEnabled: true
        )
    }
}

private struct RingState {
    var deviceName: String = "2301BS 2883"
    var manufacturerCompanyID: UInt16 = 0x1234
    var manufacturerPayload: [UInt8] = [0xE2, 0xB1, 0x20, 0x01, 0x28, 0x83, 0x23, 0x01]
    var maxPacketLength: UInt8 = 0xB4

    var timeOffsetSeconds: TimeInterval = 0

    var gender: UInt8 = 1
    var age: UInt8 = 30
    var heightCm: UInt8 = 175
    var weightKg: UInt8 = 75
    var stepLengthCm: UInt8 = 70

    var batteryLevel: UInt8 = 80
    var voltageMv: UInt16 = 420
    var temperatureTenthC: UInt16 = 365
    var currentHeartRate: UInt8 = 72
    var currentSpo2: UInt8 = 97

    var macAddress: [UInt8] = RingState.randomBytes(count: 6)
    var deviceId: [UInt8] = RingState.randomBytes(count: 6)

    var versionBCD: [UInt8] = [0x01, 0x00, 0x00, 0x00]
    var versionDateBCD: [UInt8] = [0x23, 0x08, 0x21]

    var stepCount: UInt32 = 1200
    var stepGoal: UInt32 = 8000
    var realtimeEnabled: Bool = false
    var autoSchedules: [UInt8: AutoSchedule] = [:]
    var ppgStreaming: Bool = false
    var ppgPhase: Double = 0
    var ppgBaseline: Int16 = 900
    var ppgAmplitude: Int16 = 320
    var ppgSampleRateHz: Double = 80

    static func randomBytes(count: Int) -> [UInt8] {
        var rng = SystemRandomNumberGenerator()
        return (0..<count).map { _ in UInt8.random(in: 0...255, using: &rng) }
    }
}

private struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) {
        self.state = seed
    }

    mutating func next() -> UInt64 {
        state = state &* 6364136223846793005 &+ 1
        return state
    }
}

private struct SleepConfig {
    let unitMinutes: Int
    let awakeMinutes: Int
    let remMinutes: Int
    let lightMinutes: Int
    let deepMinutes: Int

    var totalMinutes: Int {
        awakeMinutes + remMinutes + lightMinutes + deepMinutes
    }
}

private struct HrvSample {
    let hrvValue: UInt8
    let stress: UInt8
    let systolic: UInt8
    let diastolic: UInt8
}

final class RingSimulator: NSObject, CBPeripheralManagerDelegate {
    private let serviceUUID = CBUUID(string: "FFF0")
    private let writeUUID = CBUUID(string: "FFF6")
    private let notifyUUID = CBUUID(string: "FFF7")
    private let auxServiceUUID = CBUUID(string: "190E")
    private let auxWriteUUID = CBUUID(string: "0004")
    private let auxNotifyUUID = CBUUID(string: "0003")

    private var peripheralManager: CBPeripheralManager!
    private var writeCharacteristic: CBMutableCharacteristic?
    private var notifyCharacteristic: CBMutableCharacteristic?
    private var auxWriteCharacteristic: CBMutableCharacteristic?
    private var auxNotifyCharacteristic: CBMutableCharacteristic?
    private var pendingNotifications: [Data] = []
    private var lastNotification: Data?
    private var subscribedCentrals: Set<UUID> = []
    private var activeSubscriptionCounts: [UUID: Int] = [:]

    private var state = RingState()
    private var realtimeTimer: DispatchSourceTimer?
    private var measurementTimer: DispatchSourceTimer?
    private var activeMeasurementType: UInt8?
    private var ppgTimer: DispatchSourceTimer?
    private var historyRecords: [UInt8: [[UInt8]]] = [:]
    private var scenarioEnabled = false
    private var scenarioTick = 0
    private var customSleepConfig: SleepConfig?
    private var config = SimulatorConfig.demo()
    private var rng = SeededGenerator(seed: 0x2301)
    private let rngLock = NSLock()
    private let notifyQueue = DispatchQueue(label: "ringsim.notify")
    private var lastNotifyAt = Date.distantPast
    private var lastSensorUpdate = Date()
    private var clockDriftSeconds: TimeInterval = 0
    private var batteryLevelExact: Double = 80.0
    private var bleTrafficScore: Double = 0
    private var motionLevel: Double = 0
    private var glucoseMgdl: Double = 95.0
    private var moodIndex: Int = 3
    private var lastMoodUpdate = Date()
    private var menstrualCycleDay: Int = 0
    private var menstrualCycleOffset: Int = 0
    private var historyIdCounters: [UInt8: Int] = [:]

    override init() {
        super.init()
        peripheralManager = CBPeripheralManager(delegate: self, queue: nil, options: [
            CBPeripheralManagerOptionShowPowerAlertKey: true
        ])
        batteryLevelExact = Double(state.batteryLevel)
        reseedRandom()
        menstrualCycleOffset = randomInt(0...27)
        seedAutoSchedules()
        setupRealtimeTimer()
        setupMeasurementTimer()
        setupPpgTimer()
        buildScenarioHistory(days: 14)
    }

    func startAdvertising() {
        guard peripheralManager.state == .poweredOn else {
            log("Bluetooth not powered on. State: \(peripheralManager.state.rawValue)")
            return
        }
        let manufacturerData = makeManufacturerData()
        let payload: [String: Any] = [
            CBAdvertisementDataSolicitedServiceUUIDsKey: [serviceUUID],
            CBAdvertisementDataLocalNameKey: state.deviceName,
            CBAdvertisementDataManufacturerDataKey: manufacturerData
        ]
        peripheralManager.startAdvertising(payload)
        log("Advertising as \(state.deviceName)")
    }

    func stopAdvertising() {
        peripheralManager.stopAdvertising()
        log("Advertising stopped")
    }

    func updateDeviceName(_ name: String) {
        state.deviceName = name
        if peripheralManager.isAdvertising {
            stopAdvertising()
            startAdvertising()
        }
    }

    func updateBattery(_ level: UInt8) {
        state.batteryLevel = level
        batteryLevelExact = Double(level)
    }

    func updateSteps(_ count: UInt32) {
        state.stepCount = count
    }

    func updateHeartRate(_ value: UInt8) {
        state.currentHeartRate = value
    }

    func updateSpo2(_ value: UInt8) {
        state.currentSpo2 = value
    }

    func updateTemperatureC(_ value: Double) {
        let clamped = max(0, min(6553.5, value))
        state.temperatureTenthC = UInt16(clamped * 10)
        appendTemperatureRecord(value: state.temperatureTenthC, date: deviceDate())
    }

    func enableRealtime(_ enabled: Bool) {
        state.realtimeEnabled = enabled
    }

    func sendCustomNotification(_ data: Data) {
        enqueueNotification(data)
    }

    func sendRealtimeSnapshot() {
        let packets = sendVariableResponse(command: 0x09, payload: realtimeStepPayload())
        for packet in packets {
            enqueueNotification(packet)
        }
    }

    func statusText() -> String {
        let time = deviceDate()
        let scenarioStatus = scenarioEnabled ? "on" : "off"
        let glucoseText = config.glucoseEnabled ? String(format: "%.1f", glucoseMgdl) : "off"
        let moodText = config.moodEnabled ? "\(moodIndex)" : "off"
        let menstrualText = config.menstrualEnabled ? "\(menstrualCycleDay)" : "off"
        let driftText = String(format: "%.2fs", clockDriftSeconds)
        return "name=\(state.deviceName) battery=\(state.batteryLevel) steps=\(state.stepCount) hr=\(state.currentHeartRate) spo2=\(state.currentSpo2) temp=\(Double(state.temperatureTenthC) / 10) subscribed=\(subscribedCentrals.count) time=\(time) ppg=\(state.ppgStreaming) scenario=\(scenarioStatus) mode=\(config.mode.rawValue) drift=\(driftText) glucose=\(glucoseText) mood=\(moodText) cycleDay=\(menstrualText)"
    }

    func setScenarioEnabled(_ enabled: Bool) {
        scenarioEnabled = enabled
    }

    func setMode(_ mode: SimulatorMode) {
        switch mode {
        case .legacy:
            config = SimulatorConfig.legacy()
        case .demo:
            config = SimulatorConfig.demo()
        case .qa:
            config = SimulatorConfig.qa()
        case .stress:
            config = SimulatorConfig.stress()
        }
        reseedRandom()
        menstrualCycleOffset = randomInt(0...27)
        log("Mode set to \(mode.rawValue)")
    }

    func setRealismEnabled(_ enabled: Bool) {
        config.realismEnabled = enabled
        log("Realism \(enabled ? "enabled" : "disabled")")
    }

    func setBleInstability(_ enabled: Bool) {
        config.bleInstability = enabled
        log("BLE instability \(enabled ? "enabled" : "disabled")")
    }

    func setBleLossRate(_ value: Double) {
        config.bleLossRate = max(0, min(1, value))
    }

    func setBleLatency(minMs: Int, maxMs: Int) {
        config.bleMinLatencyMs = max(0, minMs)
        config.bleMaxLatencyMs = max(config.bleMinLatencyMs, maxMs)
    }

    func setBleThrottle(ms: Int) {
        config.bleThrottleMs = max(0, ms)
    }

    func setClockDriftPpm(_ ppm: Double) {
        config.clockDriftPpm = ppm
    }

    func setGlucoseEnabled(_ enabled: Bool) {
        config.glucoseEnabled = enabled
    }

    func setMenstrualEnabled(_ enabled: Bool) {
        config.menstrualEnabled = enabled
    }

    func setMoodEnabled(_ enabled: Bool) {
        config.moodEnabled = enabled
    }

    func setSleepFrameMode(_ mode: SleepFrameMode) {
        config.sleepFrameMode = mode
        log("Sleep framing set to \(mode.rawValue)")
    }

    func configSummary() -> String {
        let ble = "instability=\(config.bleInstability) loss=\(String(format: "%.2f", config.bleLossRate)) latency=\(config.bleMinLatencyMs)-\(config.bleMaxLatencyMs)ms throttle=\(config.bleThrottleMs)ms"
        let battery = "base=\(String(format: "%.2f", config.batteryDrainPerHour))%/h ppg=\(String(format: "%.2f", config.batteryPpgDrainPerHour))%/h ble=\(String(format: "%.2f", config.batteryBleDrainPerHour))%/h history=\(String(format: "%.2f", config.batteryHistoryDrain))%"
        return "mode=\(config.mode.rawValue) realism=\(config.realismEnabled) deterministic=\(config.deterministic) sleepFrame=\(config.sleepFrameMode.rawValue) ble{\(ble)} drift=\(config.clockDriftPpm)ppm battery{\(battery)} glucose=\(config.glucoseEnabled) menstrual=\(config.menstrualEnabled) mood=\(config.moodEnabled)"
    }

    func setCustomSleep(unitMinutes: Int, awakeMinutes: Int, remMinutes: Int, lightMinutes: Int, deepMinutes: Int) -> String? {
        let allowedUnits = [1, 2, 5]
        guard allowedUnits.contains(unitMinutes) else {
            return "Unit length must be 1, 2, or 5 minutes."
        }
        let totalMinutes = awakeMinutes + remMinutes + lightMinutes + deepMinutes
        guard totalMinutes > 0 else {
            return "Total sleep minutes must be greater than 0."
        }
        guard totalMinutes % unitMinutes == 0 else {
            return "Total minutes must be divisible by unit length."
        }
        let stageUnits = (
            awake: awakeMinutes / unitMinutes,
            rem: remMinutes / unitMinutes,
            light: lightMinutes / unitMinutes,
            deep: deepMinutes / unitMinutes
        )
        let stages = makeSleepStagesFromDurations(
            awakeUnits: stageUnits.awake,
            remUnits: stageUnits.rem,
            lightUnits: stageUnits.light,
            deepUnits: stageUnits.deep
        )
        let endDate = deviceDate()
        let recordDate = endDate.addingTimeInterval(-Double(totalMinutes * 60))
        let records = sleepRecordPayloads(
            startDate: recordDate,
            unitMinutes: unitMinutes,
            stages: stages
        )
        for (index, record) in records.enumerated() {
            appendHistoryRecord(command: 0x53, record: record)
            sendSleepRecordNotification(record, isFinal: index == records.count - 1)
        }
        drainBatteryForHistoryWrites(records: records.count)
        customSleepConfig = SleepConfig(
            unitMinutes: unitMinutes,
            awakeMinutes: awakeMinutes,
            remMinutes: remMinutes,
            lightMinutes: lightMinutes,
            deepMinutes: deepMinutes
        )
        return nil
    }

    func resetCustomSleep() {
        let days = max(1, historyRecords[0x51]?.count ?? 14)
        buildScenarioHistory(days: days)
        customSleepConfig = nil
    }

    func customSleepSummary() -> String {
        if let config = customSleepConfig {
            return "sleep=custom unit=\(config.unitMinutes)m awake=\(config.awakeMinutes)m rem=\(config.remMinutes)m light=\(config.lightMinutes)m deep=\(config.deepMinutes)m total=\(config.totalMinutes)m"
        }
        return defaultSleepSummary()
    }

    private func defaultSleepSummary() -> String {
        guard let records = historyRecords[0x53], !records.isEmpty else {
            return "sleep=default (no records)"
        }
        let record = records.max { (lhs, rhs) in
            (lhs.first ?? 0) < (rhs.first ?? 0)
        } ?? records[0]
        guard record.count > 9 else {
            return "sleep=default (invalid record)"
        }
        let totalUnits = Int(record[8])
        let unitMinutes = Int(record[9])
        let stageEnd = min(record.count, 10 + totalUnits)
        let stages = stageEnd > 10 ? record[10..<stageEnd] : []
        var awakeUnits = 0
        var remUnits = 0
        var lightUnits = 0
        var deepUnits = 0
        for stage in stages {
            switch stage {
            case 1:
                awakeUnits += 1
            case 2:
                lightUnits += 1
            case 3:
                deepUnits += 1
            case 5:
                remUnits += 1
            default:
                break
            }
        }
        let awakeMinutes = awakeUnits * unitMinutes
        let remMinutes = remUnits * unitMinutes
        let lightMinutes = lightUnits * unitMinutes
        let deepMinutes = deepUnits * unitMinutes
        let totalMinutes = totalUnits * unitMinutes
        return "sleep=default unit=\(unitMinutes)m awake=\(awakeMinutes)m rem=\(remMinutes)m light=\(lightMinutes)m deep=\(deepMinutes)m total=\(totalMinutes)m"
    }

    func resetScenario(days: Int = 14) {
        buildScenarioHistory(days: days)
        scenarioTick = 0
    }

    func scenarioSummary() -> String {
        let total = historyRecords.mapValues { $0.count }
        let parts = total.map { String(format: "0x%02X=%d", $0.key, $0.value) }.sorted().joined(separator: " ")
        return "scenario=\(scenarioEnabled ? "on" : "off") records{\(parts)}"
    }

    private func advanceScenario(elapsed: TimeInterval) {
        scenarioTick &+= 1
        if !config.realismEnabled {
            let phase = Double(scenarioTick % 300) / 300.0 * Double.pi * 2
            let hr = Int(72 + 10 * sin(phase))
            let spo2 = 96 + (scenarioTick % 3)
            let temp = 365 + Int(5 * sin(phase + 1.2))
            let steps = UInt32(3 + (scenarioTick % 6))

            state.currentHeartRate = UInt8(max(55, min(120, hr)))
            state.currentSpo2 = UInt8(max(90, min(99, spo2)))
            state.temperatureTenthC = UInt16(max(340, min(380, temp)))
            state.stepCount &+= steps

            if scenarioTick % 600 == 0, state.batteryLevel > 10 {
                state.batteryLevel &-= 1
                batteryLevelExact = Double(state.batteryLevel)
            }
            return
        }

        updateRealtimeMetrics(elapsed: elapsed, scenario: true, includeSteps: true)
    }

    private func historyPackets(command: UInt8, mode: UInt8) -> [Data] {
        if command == 0x53 {
            return sleepHistoryPackets(mode: mode)
        }
        guard let records = historyRecords[command], !records.isEmpty else {
            return [Data([command, 0xFF])]
        }
        if mode == 0x99 {
            historyRecords[command] = []
            historyIdCounters[command] = 0
            return [makePacket(command: command, payload: [])]
        }
        var packets: [Data] = records.map { record in
            Data([command] + record)
        }
        packets.append(Data([command, 0xFF]))
        return packets
    }

    private func sleepHistoryPackets(mode: UInt8) -> [Data] {
        let command: UInt8 = 0x53
        guard let records = historyRecords[command], !records.isEmpty else {
            return [Data([command, 0xFF])]
        }
        if mode == 0x99 {
            historyRecords[command] = []
            historyIdCounters[command] = 0
            return [makePacket(command: command, payload: [])]
        }
        let packets = sleepPackets(from: records, includeTerminator: true)
        return packets.isEmpty ? [Data([command, 0xFF])] : packets
    }

    private func nextHistoryId(for command: UInt8) -> UInt8 {
        let next = historyIdCounters[command] ?? 0
        if next > 255 {
            log("History id wrapped for 0x\(String(format: "%02X", command)). Resetting history buffer.")
            historyIdCounters[command] = 0
            historyRecords[command] = []
            return 0
        }
        historyIdCounters[command] = next + 1
        return UInt8(next)
    }

    private func appendHistoryRecord(command: UInt8, record: [UInt8]) {
        var records = historyRecords[command] ?? []
        records.append(record)
        let limit = maxHistoryRecords(for: command)
        if records.count > limit {
            let overflow = records.count - limit
            records.removeFirst(overflow)
            log("History 0x\(String(format: "%02X", command)) trimmed by \(overflow) record(s)")
        }
        historyRecords[command] = records
    }

    private func trimHistoryToLimit() {
        for (command, records) in historyRecords {
            let limit = maxHistoryRecords(for: command)
            guard records.count > limit else { continue }
            let overflow = records.count - limit
            historyRecords[command] = Array(records.dropFirst(overflow))
            log("History 0x\(String(format: "%02X", command)) trimmed by \(overflow) record(s)")
        }
    }

    private func maxHistoryRecords(for command: UInt8) -> Int {
        return config.maxHistoryRecords
    }

    private func seedHistoryCountersFromRecords() {
        historyIdCounters = [:]
        for (command, records) in historyRecords {
            let maxId = records.compactMap { $0.first }.max()
            if let maxId {
                historyIdCounters[command] = Int(maxId) + 1
            } else {
                historyIdCounters[command] = 0
            }
        }
    }

    private func appendTemperatureRecord(value: UInt16, date: Date) {
        let record = temperatureRecordPayload(id: nextHistoryId(for: 0x62), date: date, value: value)
        appendHistoryRecord(command: 0x62, record: record)
        drainBatteryForHistoryWrites(records: 1)
    }

    private func buildScenarioHistory(days: Int) {
        historyRecords = [:]
        historyIdCounters = [:]
        reseedRandom()
        if config.realismEnabled {
            buildRealisticScenarioHistory(days: days)
            return
        }
        var totalRecords: [[UInt8]] = []
        var detailRecords: [[UInt8]] = []
        var sleepRecords: [[UInt8]] = []
        var hrRecords: [[UInt8]] = []
        var singleHrRecords: [[UInt8]] = []
        var hrvRecords: [[UInt8]] = []
        var autoSpo2Records: [[UInt8]] = []
        var manualSpo2Records: [[UInt8]] = []
        var temperatureRecords: [[UInt8]] = []

        var totalId: UInt8 = 0
        var detailId: UInt8 = 0
        var sleepId: UInt8 = 0
        var hrId: UInt8 = 0
        var singleHrId: UInt8 = 0
        var hrvId: UInt8 = 0
        var autoSpo2Id: UInt8 = 0
        var manualSpo2Id: UInt8 = 0
        var tempId: UInt8 = 0

        for day in 0..<days {
            let date = sampleDate(daysAgo: day, hour: 12, minute: 0, second: 0)
            let stepBase = 5200 + Int(day) * 240 + randomInt(0...600)
            let steps = UInt32(max(1200, stepBase))
            let exerciseMinutes = UInt32(18 + (day % 5) * 6)
            let exerciseSeconds = exerciseMinutes * 60
            let distance = UInt32(Double(steps) * Double(state.stepLengthCm) / 100000.0 * 100)
            let calories = UInt32(Double(steps) * 0.04 * 100)
            let goal = UInt16(min(state.stepGoal, 65535))
            let activeMinutes = UInt32(10 + (day % 6) * 4)

            totalRecords.append(totalActivityRecordPayload(
                id: totalId,
                date: date,
                steps: steps,
                exerciseSeconds: exerciseSeconds,
                distance: distance,
                calories: calories,
                goal: goal,
                activeMinutes: activeMinutes
            ))
            totalId &+= 1

            let detailTimes = [7, 12, 19]
            for hour in detailTimes {
                let detailDate = sampleDate(daysAgo: day, hour: hour, minute: 30, second: 0)
                let segmentBase = 10 + randomInt(-2...8)
                let segments = makeStepSegments(base: segmentBase)
                detailRecords.append(detailActivityRecordPayload(id: detailId, date: detailDate, segments: segments))
                detailId &+= 1
            }

            let sleepStart = sampleDate(daysAgo: day + 1, hour: 23, minute: 10, second: 0)
            let sleepStages = makeSleepStages(length: 119)
            let sleepPatternIndex = day % 5
            let sleepTotalUnits: UInt8 = [10, 120, 120, 61, 120][sleepPatternIndex]
            let sleepUnitLength: UInt8 = [2, 2, 5, 1, 5][sleepPatternIndex]
            sleepRecords.append(sleepRecordPayload(
                id: sleepId,
                date: sleepStart,
                unitLength: sleepUnitLength,
                totalUnits: sleepTotalUnits,
                stages: sleepStages
            ))
            sleepId &+= 1

            let hrTimes = [6, 9, 12, 15, 18, 21]
            for hour in hrTimes {
                let hrDate = sampleDate(daysAgo: day, hour: hour, minute: 20, second: 0)
                let base = 65 + randomInt(-4...12)
                let values = makeHrSeries(base: base)
                hrRecords.append(continuousHrRecordPayload(id: hrId, date: hrDate, values: values))
                hrId &+= 1
            }

            let singleHrDate = sampleDate(daysAgo: day, hour: 6, minute: 50, second: 0)
            let singleHr = UInt8(max(55, min(100, 70 + randomInt(-5...10))))
            singleHrRecords.append(singleHrRecordPayload(id: singleHrId, date: singleHrDate, value: singleHr))
            singleHrId &+= 1

            let hrvDate = sampleDate(daysAgo: day + 1, hour: 22, minute: 45, second: 0)
            let hrv = UInt8(max(35, min(80, 55 + randomInt(-8...10))))
            let vascular = UInt8(max(10, min(30, 18 + randomInt(-5...6))))
            let hr = UInt8(max(55, min(95, 72 + randomInt(-6...8))))
            let stress = UInt8(max(8, min(30, 15 + randomInt(-4...8))))
            let systolic = UInt8(max(100, min(130, 120 + randomInt(-6...6))))
            let diastolic = UInt8(max(60, min(90, 80 + randomInt(-6...6))))
            hrvRecords.append(hrvRecordPayload(
                id: hrvId,
                date: hrvDate,
                hrv: hrv,
                vascular: vascular,
                heartRate: hr,
                stress: stress,
                systolic: systolic,
                diastolic: diastolic
            ))
            hrvId &+= 1

            let spo2Date = sampleDate(daysAgo: day, hour: 8, minute: 15, second: 0)
            let spo2 = UInt8(max(94, min(99, 97 + randomInt(-2...2))))
            autoSpo2Records.append(spo2RecordPayload(id: autoSpo2Id, date: spo2Date, value: spo2))
            autoSpo2Id &+= 1

            if day == 0 {
                let manualDate = sampleDate(daysAgo: day, hour: 9, minute: 5, second: 0)
                manualSpo2Records.append(spo2RecordPayload(id: manualSpo2Id, date: manualDate, value: spo2))
                manualSpo2Id &+= 1
            }

            if day < 3 {
                for slot in 0..<48 {
                    let hour = slot / 2
                    let minute = slot % 2 == 0 ? 0 : 30
                    let tempDate = sampleDate(daysAgo: day, hour: hour, minute: minute, second: 59)
                    let tempBase = 360 + randomInt(-10...15)
                    let temp = UInt16(max(330, min(380, tempBase)))
                    temperatureRecords.append(temperatureRecordPayload(id: tempId, date: tempDate, value: temp))
                    tempId &+= 1
                }
            }
        }

        historyRecords = [
            0x51: totalRecords,
            0x52: detailRecords,
            0x53: sleepRecords,
            0x54: hrRecords,
            0x55: singleHrRecords,
            0x56: hrvRecords,
            0x60: manualSpo2Records,
            0x62: temperatureRecords,
            0x66: autoSpo2Records
        ]
        trimHistoryToLimit()
        seedHistoryCountersFromRecords()

        if let latest = totalRecords.first {
            if latest.count >= 8 {
                let steps = UInt32(latest[4])
                    | (UInt32(latest[5]) << 8)
                    | (UInt32(latest[6]) << 16)
                    | (UInt32(latest[7]) << 24)
                state.stepCount = steps
            }
        }
    }

    private func buildRealisticScenarioHistory(days: Int) {
        historyRecords = [:]
        historyIdCounters = [:]
        let calendar = Calendar.current

        for day in 0..<days {
            let date = sampleDate(daysAgo: day, hour: 12, minute: 0, second: 0)
            let weekday = calendar.component(.weekday, from: date)
            let weekendBoost = (weekday == 1 || weekday == 7) ? 400 : 0
            let activityLevel = clamp(randomDouble(0.45...0.9), min: 0.35, max: 1.0)
            let stepsMean = 5200.0 + activityLevel * 5200.0 + Double(weekendBoost)
            let steps = UInt32(clamp(Int(randomNormal(mean: stepsMean, stdDev: 650)), min: 1200, max: 20000))
            let activeMinutes = UInt32(max(12, Int(Double(steps) / 240.0)))
            let exerciseSeconds = activeMinutes * 60
            let distance = UInt32(Double(steps) * Double(state.stepLengthCm) / 100000.0 * 100)
            let calories = UInt32(Double(steps) * 0.038 * 100)
            let goal = UInt16(min(state.stepGoal, 65535))
            let totalRecord = totalActivityRecordPayload(
                id: nextHistoryId(for: 0x51),
                date: date,
                steps: steps,
                exerciseSeconds: exerciseSeconds,
                distance: distance,
                calories: calories,
                goal: goal,
                activeMinutes: activeMinutes
            )
            appendHistoryRecord(command: 0x51, record: totalRecord)

            let detailTimes = [7, 12, 19]
            for hour in detailTimes {
                let detailDate = sampleDate(daysAgo: day, hour: hour, minute: 30, second: 0)
                let segmentBase = Int(6 + activityLevel * 18 + Double(randomInt(-3...4)))
                let segments = makeStepSegments(base: segmentBase)
                let detailRecord = detailActivityRecordPayload(
                    id: nextHistoryId(for: 0x52),
                    date: detailDate,
                    segments: segments
                )
                appendHistoryRecord(command: 0x52, record: detailRecord)
            }

            let sleepStartHour = 22 + randomInt(0...2)
            let sleepStartMinute = randomInt(0...50)
            let sleepStart = sampleDate(daysAgo: day + 1, hour: sleepStartHour, minute: sleepStartMinute, second: 0)
            var totalSleepMinutes = Int(randomNormal(mean: 450, stdDev: 70))
            if weekendBoost > 0 {
                totalSleepMinutes += 40
            }
            totalSleepMinutes = clamp(totalSleepMinutes, min: 330, max: 640)
            var unitMinutes = totalSleepMinutes > 520 ? 5 : 2
            var totalUnits = Int(round(Double(totalSleepMinutes) / Double(unitMinutes)))
            if totalUnits < 30 {
                totalUnits = 30
            }
            if totalUnits > config.maxSleepUnits && unitMinutes < 5 {
                unitMinutes = 5
                totalUnits = Int(round(Double(totalSleepMinutes) / Double(unitMinutes)))
            }
            let stageUnits = allocateSleepUnits(totalUnits: totalUnits)
            let stages = makeSleepStagesFromDurations(
                awakeUnits: stageUnits.awake,
                remUnits: stageUnits.rem,
                lightUnits: stageUnits.light,
                deepUnits: stageUnits.deep
            )
            let sleepRecords = sleepRecordPayloads(
                startDate: sleepStart,
                unitMinutes: unitMinutes,
                stages: stages
            )
            for record in sleepRecords {
                appendHistoryRecord(command: 0x53, record: record)
            }

            let hrTimes = [6, 9, 12, 15, 18, 21]
            for hour in hrTimes {
                let hrDate = sampleDate(daysAgo: day, hour: hour, minute: 20, second: 0)
                let hourIntensity = activityIntensity(for: hrDate, scenario: true)
                let base = Int(58 + hourIntensity * 30 + randomNormal(mean: 0, stdDev: 3))
                let values = makeHrSeries(base: base)
                let hrRecord = continuousHrRecordPayload(id: nextHistoryId(for: 0x54), date: hrDate, values: values)
                appendHistoryRecord(command: 0x54, record: hrRecord)
            }

            let restingHr = Int(60 + randomNormal(mean: 0, stdDev: 4))
            let singleHrDate = sampleDate(daysAgo: day, hour: 6, minute: 50, second: 0)
            let singleHr = UInt8(clamp(restingHr, min: 50, max: 105))
            let singleRecord = singleHrRecordPayload(id: nextHistoryId(for: 0x55), date: singleHrDate, value: singleHr)
            appendHistoryRecord(command: 0x55, record: singleRecord)

            let sleepQuality = clamp(Double(totalSleepMinutes) / 480.0, min: 0.6, max: 1.2)
            let variability = clamp(0.035 + sleepQuality * 0.02 - activityLevel * 0.01, min: 0.02, max: 0.08)
            let hrvSample = generateHrvSample(heartRate: Double(restingHr), variability: variability, motion: activityLevel * 0.3)
            let vascular = UInt8(clamp(Int(18 + (60 - Int(hrvSample.hrvValue)) / 5 + randomInt(-3...3)), min: 10, max: 30))
            let hrvDate = sampleDate(daysAgo: day + 1, hour: 22, minute: 45, second: 0)
            let hrvRecord = hrvRecordPayload(
                id: nextHistoryId(for: 0x56),
                date: hrvDate,
                hrv: hrvSample.hrvValue,
                vascular: vascular,
                heartRate: UInt8(clamp(restingHr, min: 50, max: 105)),
                stress: hrvSample.stress,
                systolic: hrvSample.systolic,
                diastolic: hrvSample.diastolic
            )
            appendHistoryRecord(command: 0x56, record: hrvRecord)

            let spo2Date = sampleDate(daysAgo: day, hour: 8, minute: 15, second: 0)
            let spo2Base = 97.0 - activityLevel * 0.6 + (sleepQuality < 0.8 ? -0.6 : 0)
            let spo2 = UInt8(clamp(Int((spo2Base + randomNormal(mean: 0, stdDev: 0.6)).rounded()), min: 92, max: 99))
            let autoSpo2 = spo2RecordPayload(id: nextHistoryId(for: 0x66), date: spo2Date, value: spo2)
            appendHistoryRecord(command: 0x66, record: autoSpo2)

            if day == 0 {
                let manualDate = sampleDate(daysAgo: day, hour: 9, minute: 5, second: 0)
                let manualRecord = spo2RecordPayload(id: nextHistoryId(for: 0x60), date: manualDate, value: spo2)
                appendHistoryRecord(command: 0x60, record: manualRecord)
            }

            if day < min(days, 10) {
                for slot in 0..<24 {
                    let hour = slot
                    let minute = 0
                    let tempDate = sampleDate(daysAgo: day, hour: hour, minute: minute, second: 59)
                    let tempC = diurnalTemperature(for: tempDate) + randomNormal(mean: 0, stdDev: 0.08)
                    let tempValue = UInt16(clamp(Int((tempC * 10).rounded()), min: 330, max: 385))
                    let tempRecord = temperatureRecordPayload(id: nextHistoryId(for: 0x62), date: tempDate, value: tempValue)
                    appendHistoryRecord(command: 0x62, record: tempRecord)
                }
            }
        }

        trimHistoryToLimit()
        seedHistoryCountersFromRecords()
        if let latest = historyRecords[0x51]?.first, latest.count >= 8 {
            let steps = UInt32(latest[4])
                | (UInt32(latest[5]) << 8)
                | (UInt32(latest[6]) << 16)
                | (UInt32(latest[7]) << 24)
            state.stepCount = steps
        }
    }

    private func totalActivityRecordPayload(
        id: UInt8,
        date: Date,
        steps: UInt32,
        exerciseSeconds: UInt32,
        distance: UInt32,
        calories: UInt32,
        goal: UInt16,
        activeMinutes: UInt32
    ) -> [UInt8] {
        var payload: [UInt8] = [id]
        payload.append(contentsOf: bcdDateBytes(date).prefix(3))
        payload.append(contentsOf: uint32LE(steps))
        payload.append(contentsOf: uint32LE(exerciseSeconds))
        payload.append(contentsOf: uint32LE(distance))
        payload.append(contentsOf: uint32LE(calories))
        payload.append(contentsOf: uint16LE(goal))
        payload.append(contentsOf: uint32LE(activeMinutes))
        return payload
    }

    private func detailActivityRecordPayload(id: UInt8, date: Date, segments: [UInt8]) -> [UInt8] {
        let paddedSegments = Array(segments.prefix(10)) + Array(repeating: 0, count: max(0, 10 - segments.count))
        let steps = UInt16(min(65535, paddedSegments.reduce(0) { $0 + UInt16($1) }))
        let calories = UInt16(min(65535, UInt32(steps) * 4))
        let distance = UInt16(min(65535, UInt32(steps) * UInt32(state.stepLengthCm) / 100))
        var payload: [UInt8] = [id, 0x00]
        payload.append(contentsOf: bcdDateBytes(date))
        payload.append(contentsOf: uint16LE(steps))
        payload.append(contentsOf: uint16LE(calories))
        payload.append(contentsOf: uint16LE(distance))
        payload.append(contentsOf: paddedSegments)
        return payload
    }

    private func sleepRecordPayload(
        id: UInt8,
        date: Date,
        unitLength: UInt8,
        totalUnits: UInt8,
        stages: [UInt8]
    ) -> [UInt8] {
        var trimmed = Array(stages.prefix(119))
        if trimmed.count < 119 {
            trimmed.append(contentsOf: Array(repeating: 0, count: 119 - trimmed.count))
        }
        if Int(totalUnits) < trimmed.count {
            for index in Int(totalUnits)..<trimmed.count {
                trimmed[index] = 0
            }
        }
        var payload: [UInt8] = [id, 0x00]
        payload.append(contentsOf: bcdDateBytes(date))
        payload.append(totalUnits)
        payload.append(unitLength)
        payload.append(contentsOf: trimmed)
        return payload
    }

    private func sleepRecordPayloads(startDate: Date, unitMinutes: Int, stages: [UInt8]) -> [[UInt8]] {
        guard unitMinutes > 0 else { return [] }
        let maxUnits = max(1, config.maxSleepUnits)
        var records: [[UInt8]] = []
        var index = 0
        var recordDate = startDate

        while index < stages.count {
            let chunk = min(maxUnits, stages.count - index)
            let chunkStages = Array(stages[index..<(index + chunk)])
            let record = sleepRecordPayload(
                id: nextHistoryId(for: 0x53),
                date: recordDate,
                unitLength: UInt8(unitMinutes),
                totalUnits: UInt8(chunk),
                stages: chunkStages
            )
            records.append(record)
            recordDate = recordDate.addingTimeInterval(TimeInterval(chunk * unitMinutes * 60))
            index += chunk
        }
        return records
    }

    private func continuousHrRecordPayload(id: UInt8, date: Date, values: [UInt8]) -> [UInt8] {
        let padded = Array(values.prefix(15)) + Array(repeating: values.last ?? 70, count: max(0, 15 - values.count))
        var payload: [UInt8] = [id, 0x00]
        payload.append(contentsOf: bcdDateBytes(date))
        payload.append(contentsOf: padded)
        return payload
    }

    private func singleHrRecordPayload(id: UInt8, date: Date, value: UInt8) -> [UInt8] {
        var payload: [UInt8] = [id, 0x00]
        payload.append(contentsOf: bcdDateBytes(date))
        payload.append(value)
        return payload
    }

    private func hrvRecordPayload(
        id: UInt8,
        date: Date,
        hrv: UInt8,
        vascular: UInt8,
        heartRate: UInt8,
        stress: UInt8,
        systolic: UInt8,
        diastolic: UInt8
    ) -> [UInt8] {
        var payload: [UInt8] = [id, 0x00]
        payload.append(contentsOf: bcdDateBytes(date))
        payload.append(contentsOf: [hrv, vascular, heartRate, stress, systolic, diastolic])
        return payload
    }

    private func spo2RecordPayload(id: UInt8, date: Date, value: UInt8) -> [UInt8] {
        var payload: [UInt8] = [id, 0x00]
        payload.append(contentsOf: bcdDateBytes(date))
        payload.append(value)
        return payload
    }

    private func temperatureRecordPayload(id: UInt8, date: Date, value: UInt16) -> [UInt8] {
        var payload: [UInt8] = [id, 0x00]
        payload.append(contentsOf: bcdDateBytes(date))
        payload.append(contentsOf: uint16LE(value))
        return payload
    }

    private func makeStepSegments(base: Int) -> [UInt8] {
        (0..<10).map { index in
            let burst = index % 3 == 0 ? randomInt(2...6) : 0
            let noise = randomInt(-3...4)
            let value = max(0, base + burst + noise)
            return UInt8(min(60, value))
        }
    }

    private func makeSleepStages(length: Int) -> [UInt8] {
        guard length > 0 else { return [] }
        var stages: [UInt8] = []
        for i in 0..<length {
            let progress = Double(i) / Double(length)
            let stage: UInt8
            if progress < 0.1 {
                stage = 1
            } else if progress < 0.55 {
                stage = 2
            } else if progress < 0.75 {
                stage = 3
            } else if progress < 0.8 {
                stage = 5
            } else {
                stage = 2
            }
            if randomInt(0...40) == 0 {
                stages.append(1)
            } else {
                stages.append(stage)
            }
        }
        return stages
    }

    private func makeSleepStagesFromDurations(awakeUnits: Int, remUnits: Int, lightUnits: Int, deepUnits: Int) -> [UInt8] {
        var stages: [UInt8] = []
        let awake = max(0, awakeUnits)
        var rem = max(0, remUnits)
        var light = max(0, lightUnits)
        var deep = max(0, deepUnits)

        let awakeStart = min(awake, max(1, awake / 3))
        let awakeEnd = max(0, awake - awakeStart)
        if awakeStart > 0 {
            stages.append(contentsOf: Array(repeating: 1, count: awakeStart))
        }

        func appendStage(_ value: UInt8, remaining: inout Int, maxChunk: Int) {
            guard remaining > 0 else { return }
            let chunk = max(1, min(maxChunk, remaining))
            stages.append(contentsOf: Array(repeating: value, count: chunk))
            remaining -= chunk
        }

        while light + deep + rem > 0 {
            appendStage(2, remaining: &light, maxChunk: 6)
            appendStage(3, remaining: &deep, maxChunk: 5)
            appendStage(5, remaining: &rem, maxChunk: 4)
        }

        if awakeEnd > 0 {
            stages.append(contentsOf: Array(repeating: 1, count: awakeEnd))
        }

        let expected = awakeUnits + remUnits + lightUnits + deepUnits
        if stages.count < expected {
            stages.append(contentsOf: Array(repeating: 2, count: expected - stages.count))
        } else if stages.count > expected {
            stages = Array(stages.prefix(expected))
        }

        return stages
    }

    private func allocateSleepUnits(totalUnits: Int) -> (awake: Int, rem: Int, light: Int, deep: Int) {
        let clampedUnits = max(1, totalUnits)
        let awakePct = randomDouble(0.05...0.12)
        let remPct = randomDouble(0.18...0.26)
        let deepPct = randomDouble(0.12...0.22)

        var awake = max(1, Int(Double(clampedUnits) * awakePct))
        let rem = max(1, Int(Double(clampedUnits) * remPct))
        var deep = max(1, Int(Double(clampedUnits) * deepPct))
        var light = clampedUnits - awake - rem - deep

        if light < 0 {
            let deficit = -light
            let reduceAwake = min(deficit, max(0, awake - 1))
            awake -= reduceAwake
            let remaining = deficit - reduceAwake
            let reduceDeep = min(remaining, max(0, deep - 1))
            deep -= reduceDeep
            light = clampedUnits - awake - rem - deep
        }
        if light < 0 {
            light = 0
        }
        return (awake: awake, rem: rem, light: light, deep: deep)
    }

    private func sendSleepRecordNotification(_ record: [UInt8], isFinal: Bool) {
        if let packet = sleepRecordPacket(record) {
            enqueueNotification(packet)
        }
        if isFinal {
            enqueueNotification(Data([0x53, 0xFF]))
        }
    }

    private func sleepPackets(from records: [[UInt8]], includeTerminator: Bool) -> [Data] {
        var packets: [Data] = []
        for record in records {
            if let packet = sleepRecordPacket(record) {
                packets.append(packet)
            }
        }
        if includeTerminator {
            packets.append(Data([0x53, 0xFF]))
        }
        return packets
    }

    private func sleepRecordPacket(_ record: [UInt8]) -> Data? {
        switch config.sleepFrameMode {
        case .legacy:
            return Data([0x53] + record)
        case .android:
            guard let payload = sleepRecordPayloadAndroid(from: record) else { return nil }
            return Data([0x53] + payload)
        }
    }

    private func sleepRecordPayloadAndroid(from record: [UInt8]) -> [UInt8]? {
        guard record.count >= 10 else { return nil }
        let id = record[0]
        let dateBytes = Array(record[2..<min(record.count, 8)])
        if dateBytes.count != 6 {
            return nil
        }
        let totalUnits = min(record[8], UInt8(120))
        let stageStart = min(record.count, 10)
        let stageValues = stageStart < record.count ? Array(record[stageStart...]) : []
        var paddedStages = Array(stageValues.prefix(120))
        if paddedStages.count < 120 {
            paddedStages.append(contentsOf: Array(repeating: 0, count: 120 - paddedStages.count))
        }
        var payload: [UInt8] = [id, 0x00]
        payload.append(contentsOf: dateBytes)
        payload.append(totalUnits)
        payload.append(contentsOf: paddedStages)
        return payload
    }

    private func makeHrSeries(base: Int) -> [UInt8] {
        (0..<15).map { idx in
            let wave = Int(4 * sin(Double(idx) / 14.0 * Double.pi * 2))
            let noise = randomInt(-2...3)
            let value = max(50, min(110, base + wave + noise))
            return UInt8(value)
        }
    }

    private func reseedRandom() {
        if config.deterministic {
            rng = SeededGenerator(seed: 0x2301)
        } else {
            let seed = UInt64(Date().timeIntervalSinceReferenceDate * 1000) ^ UInt64.random(in: 0...UInt64.max)
            rng = SeededGenerator(seed: seed)
        }
    }

    private func randomUnit() -> Double {
        if config.deterministic {
            rngLock.lock()
            let value = Double(rng.next()) / Double(UInt64.max)
            rngLock.unlock()
            return value
        }
        return Double.random(in: 0...1)
    }

    private func randomDouble(_ range: ClosedRange<Double>) -> Double {
        let unit = randomUnit()
        return range.lowerBound + (range.upperBound - range.lowerBound) * unit
    }

    private func randomInt(_ range: ClosedRange<Int>) -> Int {
        let value = randomDouble(Double(range.lowerBound)...Double(range.upperBound))
        return Int(value.rounded())
    }

    private func randomBool(probability: Double) -> Bool {
        guard probability > 0 else { return false }
        return randomUnit() < min(1, probability)
    }

    private func randomNormal(mean: Double, stdDev: Double) -> Double {
        let u1 = max(1e-9, randomUnit())
        let u2 = max(1e-9, randomUnit())
        let z0 = sqrt(-2.0 * Darwin.log(u1)) * cos(2.0 * Double.pi * u2)
        return mean + z0 * stdDev
    }

    private func clamp(_ value: Double, min lower: Double, max upper: Double) -> Double {
        return max(lower, min(upper, value))
    }

    private func clamp(_ value: Int, min lower: Int, max upper: Int) -> Int {
        return max(lower, min(upper, value))
    }

    // MARK: - CBPeripheralManagerDelegate

    func peripheralManagerDidUpdateState(_ peripheral: CBPeripheralManager) {
        switch peripheral.state {
        case .poweredOn:
            setupServiceIfNeeded()
        case .poweredOff:
            clearGattState()
            log("Bluetooth powered off")
        case .unauthorized:
            log("Bluetooth unauthorized. Check Privacy & Security settings.")
        case .unsupported:
            log("Bluetooth unsupported")
        case .resetting:
            clearGattState()
            log("Bluetooth resetting")
        case .unknown:
            log("Bluetooth state unknown")
        @unknown default:
            log("Bluetooth state unhandled")
        }
    }

    func peripheralManager(_ peripheral: CBPeripheralManager, didAdd service: CBService, error: Error?) {
        if let error {
            log("Failed to add service: \(error)")
            return
        }
        startAdvertising()
    }

    func peripheralManager(_ peripheral: CBPeripheralManager, central: CBCentral, didSubscribeTo characteristic: CBCharacteristic) {
        let centralID = central.identifier
        subscribedCentrals.insert(centralID)
        activeSubscriptionCounts[centralID, default: 0] += 1
        log("Central subscribed: \(central.identifier.uuidString)")
    }

    func peripheralManager(_ peripheral: CBPeripheralManager, central: CBCentral, didUnsubscribeFrom characteristic: CBCharacteristic) {
        let centralID = central.identifier
        let nextCount = (activeSubscriptionCounts[centralID] ?? 1) - 1
        if nextCount <= 0 {
            activeSubscriptionCounts.removeValue(forKey: centralID)
            subscribedCentrals.remove(centralID)
        } else {
            activeSubscriptionCounts[centralID] = nextCount
        }
        if activeSubscriptionCounts.isEmpty {
            rebuildGattDatabase()
        }
        log("Central unsubscribed: \(central.identifier.uuidString)")
    }

    func peripheralManager(_ peripheral: CBPeripheralManager, didReceiveRead request: CBATTRequest) {
        if request.characteristic.uuid == notifyUUID {
            request.value = lastNotification ?? Data(repeating: 0, count: 16)
            peripheral.respond(to: request, withResult: .success)
            return
        }
        if request.characteristic.uuid == auxWriteUUID {
            request.value = Data([0x00])
            peripheral.respond(to: request, withResult: .success)
            return
        }
        peripheral.respond(to: request, withResult: .attributeNotFound)
    }

    func peripheralManager(_ peripheral: CBPeripheralManager, didReceiveWrite requests: [CBATTRequest]) {
        for request in requests {
            guard let value = request.value else {
                peripheral.respond(to: request, withResult: .attributeNotFound)
                continue
            }
            recordBleActivity(bytes: value.count)
            if request.characteristic.uuid == auxWriteUUID {
                peripheral.respond(to: request, withResult: .success)
                continue
            }
            guard request.characteristic.uuid == writeUUID else {
                peripheral.respond(to: request, withResult: .attributeNotFound)
                continue
            }
            if value.count != 16 {
                log("Write length \(value.count) not supported")
                if let cmd = value.first {
                    enqueueNotification(errorResponse(for: cmd))
                }
                peripheral.respond(to: request, withResult: .invalidAttributeValueLength)
                continue
            }

            let bytes = [UInt8](value)
            log("RX: \(hex(bytes))")
            if !crcValid(bytes) {
                log("CRC invalid")
                enqueueNotification(errorResponse(for: bytes[0]))
                peripheral.respond(to: request, withResult: .success)
                continue
            }

            let responses = handleCommand(bytes)
            for response in responses {
                enqueueNotification(response)
            }
            peripheral.respond(to: request, withResult: .success)
        }
    }

    func peripheralManagerIsReady(toUpdateSubscribers peripheral: CBPeripheralManager) {
        flushPendingNotifications()
    }

    // MARK: - GATT Setup

    private func setupServiceIfNeeded() {
        if notifyCharacteristic != nil {
            return
        }
        let writeChar = CBMutableCharacteristic(
            type: writeUUID,
            properties: [.write, .writeWithoutResponse],
            value: nil,
            permissions: [.writeable]
        )
        let notifyChar = CBMutableCharacteristic(
            type: notifyUUID,
            properties: [.notify, .read],
            value: nil,
            permissions: [.readable]
        )
        let service = CBMutableService(type: serviceUUID, primary: true)
        service.characteristics = [writeChar, notifyChar]
        writeCharacteristic = writeChar
        notifyCharacteristic = notifyChar
        peripheralManager.add(service)

        let auxWriteChar = CBMutableCharacteristic(
            type: auxWriteUUID,
            properties: [.read, .write, .writeWithoutResponse],
            value: nil,
            permissions: [.readable, .writeable]
        )
        let auxNotifyChar = CBMutableCharacteristic(
            type: auxNotifyUUID,
            properties: [.notify],
            value: nil,
            permissions: []
        )
        let auxService = CBMutableService(type: auxServiceUUID, primary: true)
        auxService.characteristics = [auxWriteChar, auxNotifyChar]
        auxWriteCharacteristic = auxWriteChar
        auxNotifyCharacteristic = auxNotifyChar
        peripheralManager.add(auxService)
    }

    private func clearGattState() {
        writeCharacteristic = nil
        notifyCharacteristic = nil
        auxWriteCharacteristic = nil
        auxNotifyCharacteristic = nil
        pendingNotifications.removeAll()
        lastNotification = nil
        subscribedCentrals.removeAll()
        activeSubscriptionCounts.removeAll()
    }

    private func rebuildGattDatabase() {
        guard peripheralManager.state == .poweredOn else {
            clearGattState()
            return
        }
        if peripheralManager.isAdvertising {
            peripheralManager.stopAdvertising()
        }
        peripheralManager.removeAllServices()
        clearGattState()
        setupServiceIfNeeded()
        log("GATT database rebuilt")
    }

    private func makeManufacturerData() -> Data {
        let companyID = state.manufacturerCompanyID
        var bytes: [UInt8] = [
            UInt8(companyID & 0x00FF),
            UInt8((companyID & 0xFF00) >> 8)
        ]
        bytes.append(contentsOf: state.manufacturerPayload)
        return Data(bytes)
    }

    // MARK: - Command Handling

    private func handleCommand(_ bytes: [UInt8]) -> [Data] {
        let cmd = bytes[0]
        switch cmd {
        case 0x01:
            setDeviceTime(bytes)
            return [makePacket(command: cmd, payload: [state.maxPacketLength])]
        case 0x41:
            return [makePacket(command: cmd, payload: getTimePayload())]
        case 0x02:
            setPersonalInfo(bytes)
            return [makePacket(command: cmd, payload: [])]
        case 0x42:
            return [makePacket(command: cmd, payload: getPersonalInfoPayload())]
        case 0x05:
            setDeviceId(bytes)
            return [makePacket(command: cmd, payload: [])]
        case 0x07:
            return [makePacket(command: cmd, payload: getStepGoalPayload())]
        case 0x08:
            setStepGoal(bytes)
            return [makePacket(command: cmd, payload: [])]
        case 0x09:
            handleRealtimeRequest(bytes)
            return sendVariableResponse(command: cmd, payload: realtimeStepPayload())
        case 0x12:
            return [makePacket(command: cmd, payload: [])]
        case 0x13:
            return [makePacket(command: cmd, payload: getBatteryPayload())]
        case 0x16:
            return [makePacket(command: cmd, payload: [])]
        case 0x19:
            return [makePacket(command: cmd, payload: [])]
        case 0x21:
            return [makePacket(command: cmd, payload: getChipIdPayload())]
        case 0x22:
            return [makePacket(command: cmd, payload: getMacPayload())]
        case 0x27:
            return [makePacket(command: cmd, payload: getVersionPayload())]
        case 0x28:
            return handleMeasurementCommand(bytes)
        case 0x2A:
            setAutoSchedule(bytes)
            return [makePacket(command: cmd, payload: [])]
        case 0x2B:
            return [makePacket(command: cmd, payload: getAutoSchedulePayload(type: bytes.count > 1 ? bytes[1] : 1))]
        case 0x2E:
            return [makePacket(command: cmd, payload: [])]
        case 0x3D:
            setDeviceName(bytes)
            return [makePacket(command: cmd, payload: getDeviceNamePayload())]
        case 0x3E:
            return [makePacket(command: cmd, payload: getDeviceNamePayload())]
        case 0x51:
            if isDeleteRequest(bytes) { return [makePacket(command: cmd, payload: [])] }
            return historyPackets(command: cmd, mode: bytes.count > 1 ? bytes[1] : 0x00)
        case 0x52:
            if isDeleteRequest(bytes) { return [makePacket(command: cmd, payload: [])] }
            return historyPackets(command: cmd, mode: bytes.count > 1 ? bytes[1] : 0x00)
        case 0x53:
            if isDeleteRequest(bytes) { return [makePacket(command: cmd, payload: [])] }
            return historyPackets(command: cmd, mode: bytes.count > 1 ? bytes[1] : 0x00)
        case 0x54:
            if isDeleteRequest(bytes) { return [makePacket(command: cmd, payload: [])] }
            return historyPackets(command: cmd, mode: bytes.count > 1 ? bytes[1] : 0x00)
        case 0x55:
            if isDeleteRequest(bytes) { return [makePacket(command: cmd, payload: [])] }
            return historyPackets(command: cmd, mode: bytes.count > 1 ? bytes[1] : 0x00)
        case 0x56:
            if isDeleteRequest(bytes) { return [makePacket(command: cmd, payload: [])] }
            return historyPackets(command: cmd, mode: bytes.count > 1 ? bytes[1] : 0x00)
        case 0x60:
            if isDeleteRequest(bytes) { return [makePacket(command: cmd, payload: [])] }
            return historyPackets(command: cmd, mode: bytes.count > 1 ? bytes[1] : 0x00)
        case 0x62:
            if isDeleteRequest(bytes) { return [makePacket(command: cmd, payload: [])] }
            return historyPackets(command: cmd, mode: bytes.count > 1 ? bytes[1] : 0x00)
        case 0x63:
            return [makePacket(command: cmd, payload: [])]
        case 0x66:
            if isDeleteRequest(bytes) { return [makePacket(command: cmd, payload: [])] }
            return historyPackets(command: cmd, mode: bytes.count > 1 ? bytes[1] : 0x00)
        case 0x4B:
            return [makePacket(command: cmd, payload: [])]
        case 0x78:
            return handlePpgCommand(bytes)
        case 0x81:
            return [makePacket(command: cmd, payload: [bytes.count > 4 ? bytes[4] : 0x00])]
        case 0x82:
            return [makePacket(command: cmd, payload: [])]
        default:
            log("Unhandled command 0x\(String(format: "%02X", cmd))")
            return [makePacket(command: cmd, payload: [])]
        }
    }

    private func setDeviceTime(_ bytes: [UInt8]) {
        guard bytes.count >= 7 else { return }
        let year = bcdToInt(bytes[1])
        let month = bcdToInt(bytes[2])
        let day = bcdToInt(bytes[3])
        let hour = bcdToInt(bytes[4])
        let minute = bcdToInt(bytes[5])
        let second = bcdToInt(bytes[6])
        var components = DateComponents()
        components.calendar = Calendar.current
        components.year = 2000 + year
        components.month = month
        components.day = day
        components.hour = hour
        components.minute = minute
        components.second = second
        if let date = components.date {
            state.timeOffsetSeconds = date.timeIntervalSinceNow
            clockDriftSeconds = 0
        }
    }

    private func setPersonalInfo(_ bytes: [UInt8]) {
        guard bytes.count >= 6 else { return }
        state.gender = bytes[1]
        state.age = bytes[2]
        state.heightCm = bytes[3]
        state.weightKg = bytes[4]
        state.stepLengthCm = bytes[5]
    }

    private func setDeviceId(_ bytes: [UInt8]) {
        guard bytes.count >= 7 else { return }
        state.deviceId = Array(bytes[1...6])
    }

    private func setStepGoal(_ bytes: [UInt8]) {
        guard bytes.count >= 5 else { return }
        let goal = UInt32(bytes[1])
            | (UInt32(bytes[2]) << 8)
            | (UInt32(bytes[3]) << 16)
            | (UInt32(bytes[4]) << 24)
        state.stepGoal = goal
    }

    private func getStepGoalPayload() -> [UInt8] {
        uint32LE(state.stepGoal)
    }

    private func setDeviceName(_ bytes: [UInt8]) {
        guard bytes.count >= 2 else { return }
        var nameBytes = Array(bytes[1..<bytes.count])
        if let terminator = nameBytes.firstIndex(of: 0x00) {
            nameBytes = Array(nameBytes[0..<terminator])
        }
        if let name = String(bytes: nameBytes, encoding: .utf8), !name.isEmpty {
            updateDeviceName(name)
        }
    }

    private func getDeviceNamePayload() -> [UInt8] {
        let nameBytes = Array(state.deviceName.utf8.prefix(21))
        var payload = nameBytes
        if payload.count < 21 {
            payload.append(contentsOf: Array(repeating: 0x00, count: 21 - payload.count))
        }
        return payload
    }

    private func setAutoSchedule(_ bytes: [UInt8]) {
        guard bytes.count >= 10 else { return }
        let interval = UInt16(bytes[7]) | (UInt16(bytes[8]) << 8)
        let schedule = AutoSchedule(
            mode: bytes[1],
            startHourBcd: bytes[2],
            startMinuteBcd: bytes[3],
            endHourBcd: bytes[4],
            endMinuteBcd: bytes[5],
            weekMask: bytes[6],
            intervalMinutes: interval,
            dataType: bytes[9]
        )
        state.autoSchedules[schedule.dataType] = schedule
    }

    private func getAutoSchedulePayload(type: UInt8) -> [UInt8] {
        let schedule = state.autoSchedules[type] ?? defaultAutoSchedule(type: type)
        let interval = uint16LE(schedule.intervalMinutes)
        return [
            schedule.mode,
            schedule.startHourBcd,
            schedule.startMinuteBcd,
            schedule.endHourBcd,
            schedule.endMinuteBcd,
            schedule.weekMask,
            interval[0],
            interval[1],
            schedule.dataType
        ]
    }

    private func handleMeasurementCommand(_ bytes: [UInt8]) -> [Data] {
        guard bytes.count >= 3 else { return [makePacket(command: 0x28, payload: [])] }
        let measureType = bytes[1]
        let toggle = bytes[2]

        if measureType == 0x80 {
            let activeType = activeMeasurementType ?? 0x00
            return [makePacket(command: 0x28, payload: [0x80, activeType, 0x00, 0x00, 0x00, 0x00, 0x00])]
        }

        if toggle == 1 {
            activeMeasurementType = measureType
        } else {
            activeMeasurementType = nil
        }

        return [makePacket(command: 0x28, payload: [measureType, toggle, 0x00, 0x00, 0x00, 0x00, 0x00])]
    }

    private func handlePpgCommand(_ bytes: [UInt8]) -> [Data] {
        guard bytes.count >= 3 else { return [makePacket(command: 0x78, payload: [])] }
        let mode = bytes[1]
        let status = bytes[2]

        switch mode {
        case 1:
            state.ppgStreaming = true
            state.ppgPhase = 0
            return [makePacket(command: 0x78, payload: [0x00, 0x01])]
        case 2:
            return [makePacket(command: 0x78, payload: [status, 0x02])]
        case 3:
            state.ppgStreaming = false
            return [makePacket(command: 0x78, payload: [0x00, 0x03])]
        case 4:
            return [makePacket(command: 0x78, payload: [status, 0x04])]
        case 5:
            state.ppgStreaming = false
            return [makePacket(command: 0x78, payload: [0x00, 0x05])]
        default:
            state.ppgStreaming = false
            return [makePacket(command: 0x78, payload: [0x00, mode])]
        }
    }

    private func handleRealtimeRequest(_ bytes: [UInt8]) {
        guard bytes.count >= 3 else { return }
        let enabled = bytes[1] == 1
        state.realtimeEnabled = enabled
    }

    private func getTimePayload() -> [UInt8] {
        let date = deviceDate()
        var payload = bcdDateBytes(date)
        payload.append(UInt8(Calendar.current.component(.weekday, from: date)))
        payload.append(state.maxPacketLength)
        payload.append(contentsOf: Array(repeating: 0, count: 6))
        return payload
    }

    private func getPersonalInfoPayload() -> [UInt8] {
        var payload: [UInt8] = [
            state.gender,
            state.age,
            state.heightCm,
            state.weightKg,
            state.stepLengthCm
        ]
        payload.append(contentsOf: state.deviceId)
        payload.append(contentsOf: Array(repeating: 0, count: 3))
        return payload
    }

    private func getBatteryPayload() -> [UInt8] {
        let voltageBytes = uint16LE(state.voltageMv)
        let tempBytes = uint16LE(state.temperatureTenthC)
        var payload: [UInt8] = [
            state.batteryLevel,
            0x00,
            voltageBytes[0],
            voltageBytes[1],
            0x00,
            tempBytes[0],
            tempBytes[1]
        ]
        payload.append(contentsOf: Array(repeating: 0, count: 7))
        return payload
    }

    private func getMacPayload() -> [UInt8] {
        var payload = state.macAddress
        payload.append(contentsOf: Array(repeating: 0, count: 8))
        return payload
    }

    private func getVersionPayload() -> [UInt8] {
        var payload = state.versionBCD
        payload.append(contentsOf: state.versionDateBCD)
        payload.append(contentsOf: Array(repeating: 0, count: 7))
        return payload
    }

    private func getChipIdPayload() -> [UInt8] {
        RingState.randomBytes(count: 14)
    }

    private func isDeleteRequest(_ bytes: [UInt8]) -> Bool {
        bytes.count > 1 && bytes[1] == 0x99
    }

    private func totalActivityPayload() -> [UInt8] {
        var payload: [UInt8] = []
        for day in 0..<7 {
            let date = sampleDate(daysAgo: day, hour: 12, minute: 0, second: 0)
            let baseSteps = 4500 + day * 620
            let swing = day % 2 == 0 ? 280 : -180
            let steps = UInt32(max(1200, baseSteps + swing))
            let exerciseSeconds = UInt32(1500 + day * 220)
            let distance = UInt32(Double(steps) * Double(state.stepLengthCm) / 100000.0 * 100)
            let calories = UInt32(Double(steps) * 0.04 * 100)
            let goal = UInt16(min(state.stepGoal, 65535))
            let fastMinutes = UInt32(18 + day * 6)
            payload.append(contentsOf: totalActivityRecord(id: UInt8(day), date: date, steps: steps, exerciseSeconds: exerciseSeconds, distance: distance, calories: calories, goal: goal, fastMinutes: fastMinutes))
        }
        payload.append(0xFF)
        return payload
    }

    private func detailActivityPayload() -> [UInt8] {
        let date = sampleDate(daysAgo: 0, hour: 9, minute: 30, second: 0)
        let minuteSteps: [UInt8] = (0..<60).map { index in
            let wave = 8 * sin(Double(index) / 60.0 * Double.pi * 2)
            let burst = index % 11 == 0 ? 6 : 0
            let value = max(0, Int(14 + wave) + burst)
            return UInt8(min(60, value))
        }
        let steps = UInt16(min(65535, minuteSteps.reduce(0) { $0 + UInt16($1) }))
        let calories = UInt16(min(65535, UInt32(steps) * 4))
        let distance = UInt16(min(65535, UInt32(steps) * UInt32(state.stepLengthCm) / 100))

        var payload: [UInt8] = []
        payload.append(contentsOf: uint16LE(1))
        payload.append(contentsOf: bcdDateBytes(date))
        payload.append(contentsOf: uint16LE(steps))
        payload.append(contentsOf: uint16LE(calories))
        payload.append(contentsOf: uint16LE(distance))
        payload.append(contentsOf: minuteSteps)
        payload.append(0xFF)
        return payload
    }

    private func sleepPayload() -> [UInt8] {
        let date = sampleDate(daysAgo: 1, hour: 23, minute: 10, second: 0)
        let sleepData = Array(repeating: UInt8(1), count: 30)
            + Array(repeating: UInt8(2), count: 90)
            + Array(repeating: UInt8(1), count: 30)
            + Array(repeating: UInt8(2), count: 60)
            + Array(repeating: UInt8(1), count: 30)
        var payload: [UInt8] = []
        payload.append(contentsOf: uint16LE(1))
        payload.append(contentsOf: bcdDateBytes(date))
        payload.append(UInt8(min(255, sleepData.count)))
        payload.append(contentsOf: sleepData)
        payload.append(0xFF)
        return payload
    }

    private func heartRatePayload() -> [UInt8] {
        let date = sampleDate(daysAgo: 0, hour: 7, minute: 20, second: 0)
        let values: [UInt8] = [68, 70, 72, 75, 78, 80, 77, 74, 73, 71, 69, 70, 72, 74, 76]
        var payload: [UInt8] = []
        payload.append(contentsOf: uint16LE(1))
        payload.append(contentsOf: bcdDateBytes(date))
        payload.append(contentsOf: values)
        payload.append(0xFF)
        return payload
    }

    private func singleHeartPayload() -> [UInt8] {
        let date = sampleDate(daysAgo: 0, hour: 6, minute: 50, second: 0)
        var payload: [UInt8] = []
        payload.append(contentsOf: uint16LE(1))
        payload.append(contentsOf: bcdDateBytes(date))
        payload.append(state.currentHeartRate)
        payload.append(0xFF)
        return payload
    }

    private func hrvPayload() -> [UInt8] {
        let date = sampleDate(daysAgo: 2, hour: 22, minute: 45, second: 0)
        var payload: [UInt8] = []
        payload.append(contentsOf: uint16LE(1))
        payload.append(contentsOf: bcdDateBytes(date))
        payload.append(contentsOf: [55, 18, state.currentHeartRate, 15, 120, 80])
        payload.append(0xFF)
        return payload
    }

    private func temperaturePayload() -> [UInt8] {
        let date = sampleDate(daysAgo: 0, hour: 8, minute: 10, second: 0)
        var payload: [UInt8] = []
        payload.append(contentsOf: uint16LE(1))
        payload.append(contentsOf: bcdDateBytes(date))
        payload.append(contentsOf: uint16LE(state.temperatureTenthC))
        payload.append(0xFF)
        return payload
    }

    private func spo2Payload() -> [UInt8] {
        let date = sampleDate(daysAgo: 0, hour: 8, minute: 15, second: 0)
        var payload: [UInt8] = []
        payload.append(contentsOf: uint16LE(1))
        payload.append(contentsOf: bcdDateBytes(date))
        payload.append(state.currentSpo2)
        payload.append(0xFF)
        return payload
    }

    private func sendVariableResponse(command: UInt8, payload: [UInt8]) -> [Data] {
        var bytes = [command]
        bytes.append(contentsOf: payload)
        let maxLen = min(180, bytes.count)
        if bytes.isEmpty {
            return [Data()]
        }

        var packets: [Data] = []
        var index = 0
        while index < bytes.count {
            let end = min(index + maxLen, bytes.count)
            let chunk = Data(bytes[index..<end])
            packets.append(chunk)
            index = end
        }
        return packets
    }

    private func realtimeStepPayload() -> [UInt8] {
        let steps = state.stepCount
        let calories = UInt32(Double(steps) * 0.04 * 100)
        let distance = UInt32(Double(steps) * Double(state.stepLengthCm) / 100000.0 * 100)
        let exerciseSeconds = UInt32(max(60, Int(steps / 2)))
        let activeMinutes = UInt32(exerciseSeconds / 60)

        var payload: [UInt8] = []
        payload.append(contentsOf: uint32LE(steps))
        payload.append(contentsOf: uint32LE(calories))
        payload.append(contentsOf: uint32LE(distance))
        payload.append(contentsOf: uint32LE(exerciseSeconds))
        payload.append(contentsOf: uint32LE(activeMinutes))
        payload.append(state.currentHeartRate)
        payload.append(contentsOf: uint16LE(state.temperatureTenthC))
        return payload
    }

    // MARK: - Notifications

    private func enqueueNotification(_ data: Data) {
        notifyQueue.async { [weak self] in
            guard let self else { return }
            guard let notifyCharacteristic = self.notifyCharacteristic else { return }
            if self.config.bleInstability && self.randomBool(probability: self.config.bleLossRate) {
                return
            }
            let latencyMs = self.config.bleInstability
                ? self.randomInt(self.config.bleMinLatencyMs...self.config.bleMaxLatencyMs)
                : 0
            var delay = Double(latencyMs) / 1000.0
            let throttle = self.config.bleInstability ? Double(self.config.bleThrottleMs) / 1000.0 : 0
            if throttle > 0 {
                let since = Date().timeIntervalSince(self.lastNotifyAt)
                if since < throttle {
                    delay += throttle - since
                }
            }
            let send: () -> Void = { [weak self] in
                guard let self else { return }
                self.lastNotification = data
                if !self.peripheralManager.updateValue(data, for: notifyCharacteristic, onSubscribedCentrals: nil) {
                    self.pendingNotifications.append(data)
                }
                self.lastNotifyAt = Date()
                self.recordBleActivity(bytes: data.count)
            }
            if delay > 0 {
                self.notifyQueue.asyncAfter(deadline: .now() + delay, execute: send)
            } else {
                send()
            }
        }
    }

    private func flushPendingNotifications() {
        notifyQueue.async { [weak self] in
            guard let self else { return }
            guard let notifyCharacteristic = self.notifyCharacteristic else { return }
            while !self.pendingNotifications.isEmpty {
                let next = self.pendingNotifications[0]
                if self.peripheralManager.updateValue(next, for: notifyCharacteristic, onSubscribedCentrals: nil) {
                    self.pendingNotifications.removeFirst()
                    self.lastNotifyAt = Date()
                    self.recordBleActivity(bytes: next.count)
                } else {
                    break
                }
            }
        }
    }

    // MARK: - Helpers

    private func setupRealtimeTimer() {
        let timer = DispatchSource.makeTimerSource(queue: DispatchQueue.global())
        timer.schedule(deadline: .now() + 2, repeating: 2)
        timer.setEventHandler { [weak self] in
            guard let self else { return }
            let now = Date()
            let elapsed = now.timeIntervalSince(self.lastSensorUpdate)
            self.lastSensorUpdate = now
            self.updateClockDrift(elapsed: elapsed)
            self.updateBattery(elapsed: elapsed)
            if self.scenarioEnabled {
                self.advanceScenario(elapsed: elapsed)
            } else if self.state.realtimeEnabled {
                self.advanceLiveMetrics(elapsed: elapsed)
            }
            guard self.state.realtimeEnabled else { return }
            let packets = self.sendVariableResponse(command: 0x09, payload: self.realtimeStepPayload())
            for packet in packets {
                self.enqueueNotification(packet)
            }
        }
        timer.resume()
        realtimeTimer = timer
    }

    private func setupMeasurementTimer() {
        let timer = DispatchSource.makeTimerSource(queue: DispatchQueue.global())
        timer.schedule(deadline: .now() + 1, repeating: 1)
        timer.setEventHandler { [weak self] in
            guard let self else { return }
            guard let type = self.activeMeasurementType else { return }
            self.updateVitalsForMeasurement(elapsed: 1)
            let payload = self.measurementPayload(type: type)
            let packet = self.makePacket(command: 0x28, payload: payload)
            self.enqueueNotification(packet)
        }
        timer.resume()
        measurementTimer = timer
    }

    private func setupPpgTimer() {
        let timer = DispatchSource.makeTimerSource(queue: DispatchQueue.global())
        timer.schedule(deadline: .now() + 1, repeating: 0.2)
        timer.setEventHandler { [weak self] in
            guard let self else { return }
            guard self.state.ppgStreaming else { return }
            let payload = self.ppgSamplePayload(sampleCount: 16)
            let packets = self.sendVariableResponse(command: 0x67, payload: payload)
            for packet in packets {
                self.enqueueNotification(packet)
            }
        }
        timer.resume()
        ppgTimer = timer
    }

    // MARK: - Simulation

    private func updateClockDrift(elapsed: TimeInterval) {
        guard config.realismEnabled, config.clockDriftPpm != 0 else { return }
        clockDriftSeconds += elapsed * (config.clockDriftPpm / 1_000_000.0)
    }

    private func updateBattery(elapsed: TimeInterval) {
        guard config.realismEnabled else { return }
        let hours = max(0, elapsed) / 3600.0
        guard hours > 0 else { return }
        var drain = config.batteryDrainPerHour * hours
        if state.ppgStreaming {
            drain += config.batteryPpgDrainPerHour * hours
        }
        let bleLoad = min(1.0, bleTrafficScore)
        drain += config.batteryBleDrainPerHour * hours * bleLoad
        if drain > 0 {
            batteryLevelExact = max(0, batteryLevelExact - drain)
            state.batteryLevel = UInt8(clamp(Int(batteryLevelExact.rounded()), min: 0, max: 100))
        }
        bleTrafficScore = max(0, bleTrafficScore - hours * 0.6)
    }

    private func drainBatteryForHistoryWrites(records: Int) {
        guard config.realismEnabled, records > 0 else { return }
        let drain = Double(records) * config.batteryHistoryDrain
        if drain > 0 {
            batteryLevelExact = max(0, batteryLevelExact - drain)
            state.batteryLevel = UInt8(clamp(Int(batteryLevelExact.rounded()), min: 0, max: 100))
        }
    }

    private func recordBleActivity(bytes: Int) {
        guard config.realismEnabled else { return }
        bleTrafficScore += Double(bytes) / 120.0
    }

    private func advanceLiveMetrics(elapsed: TimeInterval) {
        updateRealtimeMetrics(elapsed: elapsed, scenario: false, includeSteps: true)
    }

    private func updateVitalsForMeasurement(elapsed: TimeInterval) {
        updateRealtimeMetrics(elapsed: elapsed, scenario: scenarioEnabled, includeSteps: false)
    }

    private func updateRealtimeMetrics(elapsed: TimeInterval, scenario: Bool, includeSteps: Bool) {
        let now = deviceDate()
        let intensity = activityIntensity(for: now, scenario: scenario)
        motionLevel = clamp(motionLevel * 0.7 + intensity * 0.3, min: 0, max: 1)

        if includeSteps {
            let rate = stepsPerSecond(for: intensity, scenario: scenario)
            let increment = max(0, Int((rate * elapsed).rounded()))
            if increment > 0 {
                state.stepCount &+= UInt32(increment)
            }
        }

        let resting = 58.0 + randomNormal(mean: 0, stdDev: 1.5)
        let hr = resting + intensity * (scenario ? 48.0 : 34.0) + randomNormal(mean: 0, stdDev: 2.5)
        state.currentHeartRate = UInt8(clamp(Int(hr.rounded()), min: 45, max: 170))

        let sleepBias = isLikelySleeping(now) ? -0.5 : 0.0
        let spo2 = 97.0 - intensity * 0.7 + sleepBias + randomNormal(mean: 0, stdDev: 0.35)
        state.currentSpo2 = UInt8(clamp(Int(spo2.rounded()), min: 90, max: 99))

        let tempC = diurnalTemperature(for: now) + intensity * 0.12 + randomNormal(mean: 0, stdDev: 0.05)
        let tempTenth = clamp(Int((tempC * 10).rounded()), min: 330, max: 385)
        state.temperatureTenthC = UInt16(tempTenth)

        if config.glucoseEnabled {
            updateGlucose(for: now)
        }
        if config.moodEnabled {
            updateMood(for: now, intensity: intensity)
        }
        if config.menstrualEnabled {
            updateMenstrual(for: now)
        }
    }

    private func activityIntensity(for date: Date, scenario: Bool) -> Double {
        let calendar = Calendar.current
        let hour = calendar.component(.hour, from: date)
        let minute = calendar.component(.minute, from: date)
        let dayOfWeek = calendar.component(.weekday, from: date)
        let weekendBoost = (dayOfWeek == 1 || dayOfWeek == 7) ? 0.06 : 0.0
        let base: Double
        switch hour {
        case 0..<5:
            base = 0.02
        case 5..<7:
            base = 0.08
        case 7..<9:
            base = 0.38
        case 9..<12:
            base = 0.18
        case 12..<14:
            base = 0.28
        case 14..<17:
            base = 0.16
        case 17..<20:
            base = 0.5
        case 20..<22:
            base = 0.2
        default:
            base = 0.05
        }
        let minuteJitter = Double(minute) / 60.0 * 0.05
        let jitter = randomDouble(-0.05...0.05) + minuteJitter
        let scale = scenario ? 1.0 : 0.75
        return clamp((base + weekendBoost + jitter) * scale, min: 0, max: 1)
    }

    private func stepsPerSecond(for intensity: Double, scenario: Bool) -> Double {
        let base = scenario ? 0.25 : 0.15
        let factor = scenario ? 2.7 : 1.8
        let mean = base + intensity * factor
        let noisy = randomNormal(mean: mean, stdDev: 0.15 + intensity * 0.25)
        return max(0, noisy)
    }

    private func diurnalTemperature(for date: Date) -> Double {
        let calendar = Calendar.current
        let hour = calendar.component(.hour, from: date)
        let minute = calendar.component(.minute, from: date)
        let hourFraction = Double(hour) + Double(minute) / 60.0
        let phase = (hourFraction - 17.0) / 24.0 * Double.pi * 2
        let baseline = 36.3 + 0.25 * sin(phase)
        return baseline
    }

    private func isLikelySleeping(_ date: Date) -> Bool {
        let hour = Calendar.current.component(.hour, from: date)
        return hour < 6 || hour >= 22
    }

    private func updateGlucose(for date: Date) {
        let calendar = Calendar.current
        let hour = calendar.component(.hour, from: date)
        let minute = calendar.component(.minute, from: date)
        let time = Double(hour) + Double(minute) / 60.0
        let meal1 = exp(-pow((time - 8.0) / 1.2, 2))
        let meal2 = exp(-pow((time - 13.0) / 1.3, 2))
        let meal3 = exp(-pow((time - 19.0) / 1.4, 2))
        let mealImpact = (meal1 + meal2 + meal3) * 28.0
        let sleepDip = isLikelySleeping(date) ? -6.0 : 0.0
        let baseline = 92.0 + randomNormal(mean: 0, stdDev: 3.5)
        let value = baseline + mealImpact + sleepDip + randomNormal(mean: 0, stdDev: 4.0)
        glucoseMgdl = clamp(value, min: 70, max: 160)
    }

    private func updateMood(for date: Date, intensity: Double) {
        guard date.timeIntervalSince(lastMoodUpdate) > 60 * 45 else { return }
        lastMoodUpdate = date
        let stressFactor = Double(currentHrvSample(heartRate: Double(state.currentHeartRate), motion: intensity).stress) / 30.0
        let adjustment = (1.0 - stressFactor) * 1.2 - intensity * 0.7
        let jitter = Double(randomInt(-1...1)) * 0.4
        let nextMood = Int((3.0 + adjustment + jitter).rounded())
        moodIndex = clamp(nextMood, min: 1, max: 5)
    }

    private func updateMenstrual(for date: Date) {
        let dayOfYear = Calendar.current.ordinality(of: .day, in: .year, for: date) ?? 0
        menstrualCycleDay = ((dayOfYear + menstrualCycleOffset) % 28) + 1
    }

    private func currentHrvSample(heartRate: Double, motion: Double) -> HrvSample {
        let variability = max(0.01, 0.045 - motion * 0.02)
        return generateHrvSample(heartRate: heartRate, variability: variability, motion: motion)
    }

    private func generateHrvSample(heartRate: Double, variability: Double, motion: Double) -> HrvSample {
        let rr = rrIntervals(heartRate: heartRate, variability: variability, count: 30, motion: motion)
        let rmssd = hrvFromRRIntervals(rr)
        let hrvValue = UInt8(clamp(Int(rmssd.rounded()), min: 20, max: 120))
        let stress = UInt8(clamp(Int((30.0 - rmssd / 3.0 + motion * 6.0).rounded()), min: 5, max: 30))
        let systolic = UInt8(clamp(Int((110.0 + motion * 18.0 + randomNormal(mean: 0, stdDev: 3.0)).rounded()), min: 95, max: 140))
        let diastolic = UInt8(clamp(Int((70.0 + motion * 12.0 + randomNormal(mean: 0, stdDev: 3.0)).rounded()), min: 60, max: 95))
        return HrvSample(hrvValue: hrvValue, stress: stress, systolic: systolic, diastolic: diastolic)
    }

    private func rrIntervals(heartRate: Double, variability: Double, count: Int, motion: Double) -> [Double] {
        let baseInterval = 60000.0 / max(40.0, heartRate)
        return (0..<count).map { _ in
            let jitter = randomNormal(mean: 0, stdDev: baseInterval * variability)
            let artifact = motion > 0.6 && randomBool(probability: 0.05 + motion * 0.06)
                ? randomNormal(mean: 0, stdDev: baseInterval * 0.25)
                : 0.0
            return max(300, baseInterval + jitter + artifact)
        }
    }

    private func hrvFromRRIntervals(_ rr: [Double]) -> Double {
        guard rr.count > 1 else { return 0 }
        var sumSquares = 0.0
        for i in 1..<rr.count {
            let diff = rr[i] - rr[i - 1]
            sumSquares += diff * diff
        }
        return sqrt(sumSquares / Double(rr.count - 1))
    }

    private func seedAutoSchedules() {
        for type in 1...4 {
            state.autoSchedules[UInt8(type)] = defaultAutoSchedule(type: UInt8(type))
        }
    }

    private func defaultAutoSchedule(type: UInt8) -> AutoSchedule {
        let interval: UInt16
        let mode: UInt8
        switch type {
        case 1:
            interval = 10
            mode = 2
        case 2:
            interval = 30
            mode = 2
        case 3:
            interval = 30
            mode = 0
        case 4:
            interval = 60
            mode = 2
        default:
            interval = 30
            mode = 2
        }
        return AutoSchedule(
            mode: mode,
            startHourBcd: intToBcd(0),
            startMinuteBcd: intToBcd(0),
            endHourBcd: intToBcd(23),
            endMinuteBcd: intToBcd(59),
            weekMask: 0xFF,
            intervalMinutes: interval,
            dataType: type
        )
    }

    private func measurementPayload(type: UInt8) -> [UInt8] {
        let sample = currentHrvSample(heartRate: Double(state.currentHeartRate), motion: motionLevel)
        let fatigue = UInt8(clamp(Int(sample.stress) + randomInt(-3...4), min: 5, max: 40))
        return [type, state.currentHeartRate, state.currentSpo2, sample.hrvValue, fatigue, sample.systolic, sample.diastolic]
    }

    private func ppgSamplePayload(sampleCount: Int) -> [UInt8] {
        let heartHz = max(0.8, Double(state.currentHeartRate) / 60.0)
        let phaseStep = (Double.pi * 2 * heartHz) / state.ppgSampleRateHz
        let baseline = Double(state.ppgBaseline)
        let amplitude = Double(state.ppgAmplitude)
        var payload: [UInt8] = [0x00, 0x00]

        for _ in 0..<sampleCount {
            let normalizedPhase = (state.ppgPhase / (Double.pi * 2)).truncatingRemainder(dividingBy: 1)
            var value: Double
            if config.realismEnabled {
                let systolic = exp(-pow((normalizedPhase - 0.2) / 0.05, 2))
                let diastolic = 0.4 * exp(-pow((normalizedPhase - 0.5) / 0.12, 2))
                let wave = systolic + diastolic
                let motionNoise = 8.0 + motionLevel * 14.0
                value = baseline + amplitude * wave + randomNormal(mean: 0, stdDev: motionNoise)
                let artifactChance = config.ppgArtifactRate + motionLevel * 0.08
                if randomBool(probability: artifactChance) {
                    value += randomNormal(mean: 0, stdDev: 80 + motionLevel * 120)
                }
                let missingChance = config.ppgMissingSampleRate + motionLevel * 0.03
                if randomBool(probability: missingChance) {
                    value = baseline
                }
            } else {
                let noise = Double(randomInt(-12...12))
                value = baseline + amplitude * sin(state.ppgPhase) + noise
            }
            let clamped = max(0, min(4095, Int(value.rounded())))
            let word = UInt16(clamped)
            payload.append(UInt8((word >> 8) & 0xFF))
            payload.append(UInt8(word & 0xFF))
            state.ppgPhase += phaseStep
            if state.ppgPhase > Double.pi * 2 {
                state.ppgPhase -= Double.pi * 2
            }
        }

        return payload
    }

    private func sampleDate(daysAgo: Int, hour: Int, minute: Int, second: Int) -> Date {
        let calendar = Calendar.current
        let base = calendar.date(byAdding: .day, value: -daysAgo, to: Date()) ?? Date()
        var components = calendar.dateComponents([.year, .month, .day], from: base)
        components.hour = hour
        components.minute = minute
        components.second = second
        return calendar.date(from: components) ?? base
    }

    private func totalActivityRecord(id: UInt8, date: Date, steps: UInt32, exerciseSeconds: UInt32, distance: UInt32, calories: UInt32, goal: UInt16, fastMinutes: UInt32) -> [UInt8] {
        var payload: [UInt8] = [id]
        payload.append(contentsOf: bcdDateBytes(date).prefix(3))
        payload.append(contentsOf: uint32LE(steps))
        payload.append(contentsOf: uint32LE(exerciseSeconds))
        payload.append(contentsOf: uint32LE(distance))
        payload.append(contentsOf: uint32LE(calories))
        payload.append(contentsOf: uint16LE(goal))
        payload.append(contentsOf: uint32LE(fastMinutes))
        return payload
    }

    private func uint16LE(_ value: UInt16) -> [UInt8] {
        [UInt8(value & 0xFF), UInt8((value >> 8) & 0xFF)]
    }

    private func uint32LE(_ value: UInt32) -> [UInt8] {
        [
            UInt8(value & 0xFF),
            UInt8((value >> 8) & 0xFF),
            UInt8((value >> 16) & 0xFF),
            UInt8((value >> 24) & 0xFF)
        ]
    }

    private func deviceDate() -> Date {
        let drift = config.realismEnabled ? clockDriftSeconds : 0
        return Date().addingTimeInterval(state.timeOffsetSeconds + drift)
    }

    private func bcdDateBytes(_ date: Date) -> [UInt8] {
        let calendar = Calendar.current
        let year = calendar.component(.year, from: date) % 100
        let month = calendar.component(.month, from: date)
        let day = calendar.component(.day, from: date)
        let hour = calendar.component(.hour, from: date)
        let minute = calendar.component(.minute, from: date)
        let second = calendar.component(.second, from: date)
        return [
            intToBcd(year),
            intToBcd(month),
            intToBcd(day),
            intToBcd(hour),
            intToBcd(minute),
            intToBcd(second)
        ]
    }

    private func intToBcd(_ value: Int) -> UInt8 {
        let tens = value / 10
        let ones = value % 10
        return UInt8((tens << 4) | ones)
    }

    private func bcdToInt(_ value: UInt8) -> Int {
        let tens = Int(value >> 4)
        let ones = Int(value & 0x0F)
        return tens * 10 + ones
    }

    private func makePacket(command: UInt8, payload: [UInt8]) -> Data {
        var bytes = [UInt8](repeating: 0, count: 16)
        bytes[0] = command
        let copyCount = min(14, payload.count)
        if copyCount > 0 {
            for i in 0..<copyCount {
                bytes[1 + i] = payload[i]
            }
        }
        bytes[15] = crcByte(for: bytes)
        return Data(bytes)
    }

    private func errorResponse(for command: UInt8) -> Data {
        let errorCmd = command | 0x80
        return makePacket(command: errorCmd, payload: [])
    }

    private func crcValid(_ bytes: [UInt8]) -> Bool {
        return bytes.count == 16 && bytes[15] == crcByte(for: bytes)
    }

    private func crcByte(for bytes: [UInt8]) -> UInt8 {
        var sum: UInt8 = 0
        for i in 0..<15 {
            sum &+= bytes[i]
        }
        return sum
    }

    private func hex(_ bytes: [UInt8]) -> String {
        bytes.map { String(format: "%02X", $0) }.joined(separator: " ")
    }

    private func log(_ message: String) {
        print("[RingSim] \(message)")
    }
}

final class CommandLineInterface: @unchecked Sendable {
    private let simulator: RingSimulator

    init(simulator: RingSimulator) {
        self.simulator = simulator
    }

    func start() {
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            self?.readLoop()
        }
        print(helpText())
    }

    private func readLoop() {
        while let line = readLine() {
            handle(line: line)
        }
    }

    private func handle(line: String) {
        let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let parts = trimmed.split(separator: " ").map(String.init)
        let command = parts[0].lowercased()

        switch command {
        case "help":
            print(helpText())
        case "status":
            print(simulator.statusText())
        case "mode":
            guard parts.count >= 2 else {
                print("Usage: mode legacy|demo|qa|stress")
                return
            }
            if let mode = SimulatorMode(rawValue: parts[1].lowercased()) {
                simulator.setMode(mode)
            } else {
                print("Usage: mode legacy|demo|qa|stress")
            }
        case "sim":
            guard parts.count >= 2 else {
                print(simulator.configSummary())
                return
            }
            switch parts[1].lowercased() {
            case "status":
                print(simulator.configSummary())
            case "realism":
                guard parts.count >= 3 else {
                    print("Usage: sim realism on|off")
                    return
                }
                simulator.setRealismEnabled(parts[2].lowercased() == "on")
            case "ble":
                guard parts.count >= 3 else {
                    print("Usage: sim ble on|off | sim ble loss <0-1> | sim ble latency <minMs> <maxMs> | sim ble throttle <ms>")
                    return
                }
                let sub = parts[2].lowercased()
                if sub == "on" || sub == "off" {
                    simulator.setBleInstability(sub == "on")
                } else if sub == "loss", parts.count >= 4, let value = Double(parts[3]) {
                    simulator.setBleLossRate(value)
                } else if sub == "latency", parts.count >= 5,
                          let minMs = Int(parts[3]),
                          let maxMs = Int(parts[4]) {
                    simulator.setBleLatency(minMs: minMs, maxMs: maxMs)
                } else if sub == "throttle", parts.count >= 4, let ms = Int(parts[3]) {
                    simulator.setBleThrottle(ms: ms)
                } else {
                    print("Usage: sim ble on|off | sim ble loss <0-1> | sim ble latency <minMs> <maxMs> | sim ble throttle <ms>")
                }
            case "drift":
                guard parts.count >= 3, let ppm = Double(parts[2]) else {
                    print("Usage: sim drift <ppm>")
                    return
                }
                simulator.setClockDriftPpm(ppm)
            case "glucose":
                guard parts.count >= 3 else {
                    print("Usage: sim glucose on|off")
                    return
                }
                simulator.setGlucoseEnabled(parts[2].lowercased() == "on")
            case "menstrual":
                guard parts.count >= 3 else {
                    print("Usage: sim menstrual on|off")
                    return
                }
                simulator.setMenstrualEnabled(parts[2].lowercased() == "on")
            case "mood":
                guard parts.count >= 3 else {
                    print("Usage: sim mood on|off")
                    return
                }
                simulator.setMoodEnabled(parts[2].lowercased() == "on")
            default:
                print("Usage: sim status | sim realism on|off | sim ble ... | sim drift <ppm> | sim glucose on|off | sim menstrual on|off | sim mood on|off")
            }
        case "scenario":
            guard parts.count >= 2 else {
                print("Usage: scenario on|off|reset|status [days]")
                return
            }
            switch parts[1].lowercased() {
            case "on":
                simulator.setScenarioEnabled(true)
            case "off":
                simulator.setScenarioEnabled(false)
            case "reset":
                let days = parts.count >= 3 ? Int(parts[2]) ?? 14 : 14
                simulator.resetScenario(days: max(1, days))
            case "status":
                print(simulator.scenarioSummary())
            default:
                print("Usage: scenario on|off|reset|status [days]")
            }
        case "sleep":
            guard parts.count >= 2 else {
                print("Usage: sleep set <unit-min> <awake-min> <rem-min> <light-min> <deep-min> | sleep reset | sleep status | sleep format <legacy|android>")
                return
            }
            switch parts[1].lowercased() {
            case "set":
                guard parts.count >= 7,
                      let unit = Int(parts[2]),
                      let awake = Int(parts[3]),
                      let rem = Int(parts[4]),
                      let light = Int(parts[5]),
                      let deep = Int(parts[6]) else {
                    print("Usage: sleep set <unit-min> <awake-min> <rem-min> <light-min> <deep-min>")
                    return
                }
                if let error = simulator.setCustomSleep(
                    unitMinutes: unit,
                    awakeMinutes: awake,
                    remMinutes: rem,
                    lightMinutes: light,
                    deepMinutes: deep
                ) {
                    print(error)
                } else {
                    print(simulator.customSleepSummary())
                }
            case "reset":
                simulator.resetCustomSleep()
            case "status":
                print(simulator.customSleepSummary())
            case "format":
                guard parts.count >= 3 else {
                    print("Usage: sleep format legacy|android")
                    return
                }
                if let mode = SleepFrameMode(rawValue: parts[2].lowercased()) {
                    simulator.setSleepFrameMode(mode)
                } else {
                    print("Usage: sleep format legacy|android")
                }
            default:
                print("Usage: sleep set <unit-min> <awake-min> <rem-min> <light-min> <deep-min> | sleep reset | sleep status | sleep format <legacy|android>")
            }
        case "name":
            guard parts.count >= 2 else {
                print("Usage: name <device-name>")
                return
            }
            simulator.updateDeviceName(parts[1])
        case "battery":
            guard parts.count >= 2, let value = UInt8(parts[1]) else {
                print("Usage: battery <0-100>")
                return
            }
            simulator.updateBattery(value)
        case "hr":
            guard parts.count >= 2, let value = UInt8(parts[1]) else {
                print("Usage: hr <bpm>")
                return
            }
            simulator.updateHeartRate(value)
        case "spo2":
            guard parts.count >= 2, let value = UInt8(parts[1]) else {
                print("Usage: spo2 <0-100>")
                return
            }
            simulator.updateSpo2(value)
        case "temp":
            guard parts.count >= 2, let value = Double(parts[1]) else {
                print("Usage: temp <celsius>")
                return
            }
            simulator.updateTemperatureC(value)
        case "steps":
            guard parts.count >= 2, let value = UInt32(parts[1]) else {
                print("Usage: steps <count>")
                return
            }
            simulator.updateSteps(value)
            simulator.sendRealtimeSnapshot()
        case "realtime":
            guard parts.count >= 2 else {
                print("Usage: realtime on|off")
                return
            }
            let enabled = parts[1].lowercased() == "on"
            simulator.enableRealtime(enabled)
        case "advertise":
            guard parts.count >= 2 else {
                print("Usage: advertise on|off")
                return
            }
            if parts[1].lowercased() == "on" {
                simulator.startAdvertising()
            } else {
                simulator.stopAdvertising()
            }
        case "send":
            guard parts.count >= 2 else {
                print("Usage: send <hex-bytes>")
                return
            }
            let hexString = parts.dropFirst().joined()
            guard let data = parseHex(hexString) else {
                print("Invalid hex payload")
                return
            }
            simulator.sendCustomNotification(data)
        default:
            print("Unknown command. Type 'help'.")
        }
    }

    private func parseHex(_ string: String) -> Data? {
        let cleaned = string
            .replacingOccurrences(of: "0x", with: "")
            .replacingOccurrences(of: "0X", with: "")
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: ",", with: "")
        guard cleaned.count % 2 == 0 else { return nil }
        var bytes: [UInt8] = []
        var index = cleaned.startIndex
        while index < cleaned.endIndex {
            let nextIndex = cleaned.index(index, offsetBy: 2)
            let byteString = String(cleaned[index..<nextIndex])
            guard let byte = UInt8(byteString, radix: 16) else { return nil }
            bytes.append(byte)
            index = nextIndex
        }

        if bytes.count == 15 {
            var withCrc = bytes
            withCrc.append(crcByte(for: withCrc))
            return Data(withCrc)
        }
        if bytes.count == 16 {
            return Data(bytes)
        }
        return nil
    }

    private func crcByte(for bytes: [UInt8]) -> UInt8 {
        var sum: UInt8 = 0
        for i in 0..<min(15, bytes.count) {
            sum &+= bytes[i]
        }
        return sum
    }

    private func helpText() -> String {
        return """
Commands:
  help                     Show this help
  status                   Show current simulator state
  mode legacy|demo|qa|stress
                           Set simulator realism mode
  sim status               Show simulator config
  sim realism on|off       Toggle realistic sensor modeling
  sim ble on|off            Toggle BLE instability
  sim ble loss <0-1>       Set BLE packet loss rate
  sim ble latency <minMs> <maxMs>
                           Set BLE latency range
  sim ble throttle <ms>    Throttle BLE notify cadence
  sim drift <ppm>          Set clock drift in ppm
  sim glucose on|off       Toggle glucose simulation
  sim menstrual on|off     Toggle menstrual cycle simulation
  sim mood on|off          Toggle mood simulation
  scenario on|off          Enable or disable scenario playback
  scenario reset [days]    Rebuild scenario history (default 14 days)
  scenario status          Show scenario record counts
  sleep set <unit-min> <awake-min> <rem-min> <light-min> <deep-min>
                           Override latest sleep record
  sleep reset              Rebuild scenario history (clears override)
  sleep status             Show custom sleep config
  sleep format legacy|android
                           Set sleep history framing (default: legacy)
  name <device-name>       Set BLE advertised name
  advertise on|off         Toggle advertising
  battery <0-100>          Set battery percentage
  hr <bpm>                 Set current heart rate
  spo2 <0-100>             Set current SpO2 percentage
  temp <celsius>           Set temperature in Celsius
  steps <count>            Set step count and send one realtime packet
  realtime on|off          Enable or disable periodic realtime steps
  send <hex-bytes>         Send a raw 15 or 16 byte packet (CRC auto for 15)
"""
    }
}

let simulator = RingSimulator()
let cli = CommandLineInterface(simulator: simulator)
cli.start()
RunLoop.main.run()
