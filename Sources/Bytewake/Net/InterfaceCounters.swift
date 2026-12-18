import Darwin
import Foundation

struct NetTotals: Equatable {
    var rx: UInt64 = 0
    var tx: UInt64 = 0
}

/// Reads 64-bit cumulative byte counters for physical network interfaces.
enum InterfaceCounters {
    static func isPhysical(_ name: String) -> Bool {
        name.hasPrefix("en") || name.hasPrefix("pdp_ip")
    }

    static func read() -> NetTotals {
        readAll().values.reduce(into: NetTotals()) { $0.rx &+= $1.rx; $0.tx &+= $1.tx }
    }

    static func readAll() -> [String: NetTotals] {
        var mib: [Int32] = [CTL_NET, PF_ROUTE, 0, 0, NET_RT_IFLIST2, 0]
        var len = 0
        guard sysctl(&mib, UInt32(mib.count), nil, &len, nil, 0) == 0, len > 0 else { return [:] }
        var buf = [UInt8](repeating: 0, count: len)
        guard sysctl(&mib, UInt32(mib.count), &buf, &len, nil, 0) == 0 else { return [:] }

        var result: [String: NetTotals] = [:]
        buf.withUnsafeBytes { raw in
            var offset = 0
            while offset + MemoryLayout<if_msghdr>.size <= len {
                let hdr = raw.load(fromByteOffset: offset, as: if_msghdr.self)
                let msgLen = Int(hdr.ifm_msglen)
                if msgLen <= 0 { break }
                if Int32(hdr.ifm_type) == RTM_IFINFO2 {
                    let msg = raw.load(fromByteOffset: offset, as: if_msghdr2.self)
                    var nameBuf = [CChar](repeating: 0, count: Int(IF_NAMESIZE))
                    if if_indextoname(UInt32(msg.ifm_index), &nameBuf) != nil {
                        let name = String(cString: nameBuf)
                        if isPhysical(name) {
                            result[name] = NetTotals(rx: msg.ifm_data.ifi_ibytes, tx: msg.ifm_data.ifi_obytes)
                        }
                    }
                }
                offset += msgLen
            }
        }
        return result
    }
}
