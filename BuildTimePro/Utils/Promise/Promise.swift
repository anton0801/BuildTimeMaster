import Foundation

final class Promise<T> {
    
    private enum State {
        case pending
        case resolved(T)
    }
    
    private var state: State = .pending
    private var listeners: [(T) -> Void] = []
    private let lock = NSLock()
    
    func resolve(_ value: T) {
        lock.lock()
        
        guard case .pending = state else {
            lock.unlock()
            return
        }
        
        state = .resolved(value)
        let toFire = listeners
        listeners = []
        lock.unlock()
        
        for listener in toFire {
            listener(value)
        }
    }
    
    func then(_ listener: @escaping (T) -> Void) {
        lock.lock()
        
        switch state {
        case .pending:
            listeners.append(listener)
            lock.unlock()
        case .resolved(let value):
            lock.unlock()
            listener(value)
        }
    }
    
    func await() async -> T {
        await withCheckedContinuation { continuation in
            then { value in
                continuation.resume(returning: value)
            }
        }
    }
}
