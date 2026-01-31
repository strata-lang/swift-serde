public protocol CodableWrapper {
    associatedtype WrappedCodable
    init(_ wrappedCodable: WrappedCodable)
    func unwrap() -> WrappedCodable
}

extension CodableWrapper {
    public init?(_ wrappedCodable: WrappedCodable?) {
        guard let wrappedCodable = wrappedCodable else {
            return nil
        }
        self.init(wrappedCodable)
    }
}

extension Optional: CodableWrapper where Wrapped: CodableWrapper {
    public typealias WrappedCodable = Wrapped.WrappedCodable?
    
    public init(_ wrappedCodable: WrappedCodable) {
        self = wrappedCodable.map { Wrapped($0) }
    }
    
    public func unwrap() -> WrappedCodable {
        return self?.unwrap()
    }
}

extension Array: CodableWrapper where Element: CodableWrapper {
    public typealias WrappedCodable = [Element.WrappedCodable]
    
    public init(_ wrappedCodable: WrappedCodable) {
        self = wrappedCodable.map { Element($0) }
    }
    
    public func unwrap() -> [Element.WrappedCodable] {
        return map { $0.unwrap() }
    }
}

extension Set: CodableWrapper where Element: CodableWrapper, Element.WrappedCodable: Hashable {
    public typealias WrappedCodable = Set<Element.WrappedCodable>
    
    public init(_ wrappedCodable: Set<Element.WrappedCodable>) {
        self = .init(wrappedCodable.map { Element($0) })
    }
    
    public func unwrap() -> WrappedCodable {
        .init(map { $0.unwrap() })
    }
}

extension Dictionary: CodableWrapper where Value: CodableWrapper {
    public typealias WrappedCodable = [Key: Value.WrappedCodable]
    
    public init(_ wrappedCodable: WrappedCodable) {
        self = wrappedCodable.mapValues { Value($0) }
    }
    
    public func unwrap() -> WrappedCodable {
        mapValues { $0.unwrap() }
    }
}
