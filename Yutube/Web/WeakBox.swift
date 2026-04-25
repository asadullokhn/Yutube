import Foundation

@MainActor
final class WeakBox<T: AnyObject> {
    weak var value: T?
}
