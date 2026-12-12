import Foundation
// ZIP store-only, no third-party dependencies. Export names are fixed and ASCII.
public enum PilotZIP {
    private static func crc(_ data:Data)->UInt32 { var c:UInt32=0xffffffff; for byte in data { c ^= UInt32(byte); for _ in 0..<8 {c = (c>>1) ^ ((c&1)==1 ? 0xedb88320:0)} }; return c ^ 0xffffffff }
    public static func make(_ files:[String:Data]) throws -> Data {
        guard files.count<=100, files.values.allSatisfy({$0.count<=8*1024*1024}) else {throw EngineError.invalid("Exportação excessiva")}
        var out=Data(), central=Data()
        func u16(_ n:UInt16,_ d:inout Data){d.append(UInt8(truncatingIfNeeded:n));d.append(UInt8(truncatingIfNeeded:n>>8))}
        func u32(_ n:UInt32,_ d:inout Data){u16(UInt16(truncatingIfNeeded:n),&d);u16(UInt16(truncatingIfNeeded:n>>16),&d)}
        for (name,data) in files.sorted(by:{$0.key<$1.key}) {
            guard name.range(of:"^[a-z][a-z0-9_-]*\\.json$",options:.regularExpression) != nil else {throw EngineError.invalid("Nome inválido")}
            let n=Data(name.utf8), len=UInt32(data.count), checksum=crc(data), offset=UInt32(out.count)
            u32(0x04034b50,&out); for v:UInt16 in [20,0,0,0,33] {u16(v,&out)}; for v in [checksum,len,len] {u32(v,&out)}; u16(UInt16(n.count),&out);u16(0,&out);out.append(n);out.append(data)
            u32(0x02014b50,&central);for v:UInt16 in [20,20,0,0,0,33] {u16(v,&central)};for v in [checksum,len,len] {u32(v,&central)};u16(UInt16(n.count),&central);for _ in 0..<4 {u16(0,&central)};u32(0,&central);u32(offset,&central);central.append(n)
        }
        let start=UInt32(out.count);out.append(central);u32(0x06054b50,&out);u16(0,&out);u16(0,&out);u16(UInt16(files.count),&out);u16(UInt16(files.count),&out);u32(UInt32(central.count),&out);u32(start,&out);u16(0,&out);return out
    }
}
