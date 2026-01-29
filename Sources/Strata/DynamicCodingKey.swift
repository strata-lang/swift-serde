/**
 Implementation of the `CodingKey` protocol to used by the LosslessStringConvertible extenstions when encoding and decoding key value pairs in dictionaries.
 */
struct DynamicCodingKey: CodingKey {
    let stringValue: String
    let intValue: Int?
    
    init<T: LosslessStringConvertible>(_ value: T) {
        self.stringValue = String(value)
        self.intValue = nil
    }
    
    init?(stringValue: String) {
        self.stringValue = stringValue
        self.intValue = nil
    }
    
    init?(intValue: Int) {
        self.stringValue = String(intValue)
        self.intValue = intValue
    }
}
