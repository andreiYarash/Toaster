import UIKit

@objc public enum ToastPosition: Int, RawRepresentable {
  case top
  case bottom
}

open class ToastView: UIView {

  // MARK: Properties

  open var text: String? {
    get { return self.textLabel.text }
    set { self.textLabel.text = newValue }
  }

  open var attributedText: NSAttributedString? {
    get { return self.textLabel.attributedText }
    set { self.textLabel.attributedText = newValue }
  }

  // MARK: Appearance

  /// The background view's color.
  override open dynamic var backgroundColor: UIColor? {
    get { return self.backgroundView.backgroundColor }
    set { self.backgroundView.backgroundColor = newValue }
  }

  /// The background view's corner radius.
  @objc open dynamic var cornerRadius: CGFloat {
    get { return self.backgroundView.layer.cornerRadius }
    set { self.backgroundView.layer.cornerRadius = newValue }
  }

  /// The inset of the text label.
  @objc open dynamic var textInsets = UIEdgeInsets(top: 6, left: 10, bottom: 6, right: 10)

  /// The color of the text label's text.
  @objc open dynamic var textColor: UIColor? {
    get { return self.textLabel.textColor }
    set { self.textLabel.textColor = newValue }
  }

  /// The font of the text label.
  @objc open dynamic var font: UIFont? {
    get { return self.textLabel.font }
    set { self.textLabel.font = newValue }
  }

  /// The bottom offset from the screen's bottom in portrait mode.
  @objc open dynamic var bottomOffsetPortrait: CGFloat = {
    switch UIDevice.current.userInterfaceIdiom {
    // specific values
    case .phone: return 30
    case .pad: return 60
    case .tv: return 90
    case .carPlay: return 30
    case .mac: return 60
    case .vision: return 60
    // default values
    case .unspecified: fallthrough
    @unknown default: return 30
    }
  }()

  /// The bottom offset from the screen's bottom in landscape mode.
  @objc open dynamic var bottomOffsetLandscape: CGFloat = {
    switch UIDevice.current.userInterfaceIdiom {
    // specific values
    case .phone: return 20
    case .pad: return 40
    case .tv: return 60
    case .carPlay: return 20
    case .mac: return 40
    case .vision: return 40
    // default values
    case .unspecified: fallthrough
    @unknown default: return 20
    }
  }()
  
  @objc open dynamic var topOffset: CGFloat = 60
  
  @objc open dynamic var position: ToastPosition = .bottom
  
  /// If this value is `true` and SafeArea is available,
  /// `safeAreaInsets.bottom` will be added to the `bottomOffsetPortrait` and `bottomOffsetLandscape`.
  /// Default value: false
  @objc open dynamic var useSafeAreaOffset: Bool = false

  /// The width ratio of toast view in window, specified as a value from 0.0 to 1.0.
  /// Default value: 0.875
  @objc open dynamic var maxWidthRatio: CGFloat = (280.0 / 320.0)
  
  /// The shape of the layer’s shadow.
  @objc open dynamic var shadowPath: CGPath? {
    get { return self.layer.shadowPath }
    set { self.layer.shadowPath = newValue }
  }
  
  /// The color of the layer’s shadow.
  @objc open dynamic var shadowColor: UIColor? {
    get { return self.layer.shadowColor.flatMap { UIColor(cgColor: $0) } }
    set { self.layer.shadowColor = newValue?.cgColor }
  }
  
  /// The opacity of the layer’s shadow.
  @objc open dynamic var shadowOpacity: Float {
    get { return self.layer.shadowOpacity }
    set { self.layer.shadowOpacity = newValue }
  }
  
  /// The offset (in points) of the layer’s shadow.
  @objc open dynamic var shadowOffset: CGSize {
    get { return self.layer.shadowOffset }
    set { self.layer.shadowOffset = newValue }
  }
  
  /// The blur radius (in points) used to render the layer’s shadow.
  @objc open dynamic var shadowRadius: CGFloat {
    get { return self.layer.shadowRadius }
    set { self.layer.shadowRadius = newValue }
  }

  // MARK: UI

  private let backgroundView: UIView = {
    let `self` = UIView()
    self.backgroundColor = UIColor(white: 0, alpha: 0.7)
    self.layer.cornerRadius = 5
    self.clipsToBounds = true
    return self
  }()
  
  private let textLabel: UILabel = {
    let `self` = UILabel()
    self.textColor = .white
    self.backgroundColor = .clear
    self.font = {
      switch UIDevice.current.userInterfaceIdiom {
      // specific values
      case .phone: return .systemFont(ofSize: 12)
      case .pad: return .systemFont(ofSize: 16)
      case .tv: return .systemFont(ofSize: 20)
      case .carPlay: return .systemFont(ofSize: 12)
      case .mac: return .systemFont(ofSize: 16)
      case .vision: return .systemFont(ofSize: 16)
      // default values
      case .unspecified: fallthrough
      @unknown default: return .systemFont(ofSize: 12)
      }
    }()
    self.numberOfLines = 0
    self.lineBreakMode = .byWordWrapping
    self.textAlignment = .center
    return self
  }()


  // MARK: Initializing

  public init() {
    super.init(frame: .zero)
    self.isUserInteractionEnabled = false
    self.addSubview(self.backgroundView)
    self.addSubview(self.textLabel)
  }

  required convenience public init?(coder aDecoder: NSCoder) {
    self.init()
  }

  /// Invoked when the toast leaves the hierarchy while it is still supposed to be visible.
  var onRemovedFromWindow: (() -> Void)?

  override open func didMoveToWindow() {
    super.didMoveToWindow()
    if self.window == nil {
      self.onRemovedFromWindow?()
    }
  }


  // MARK: Layout

  override open func layoutSubviews() {
    super.layoutSubviews()
    // Lay out in the superview's bounds. The window frame can differ from those
    // bounds after a scene attach or rotation, and using it shifts the toast.
    // Position in the superview's own coordinates. Swapping width and height from
    // `statusBarOrientation` is wrong when that value is `.unknown`: the toast is
    // then centered in the screen height and slides off the right edge.
    let containerSize = self.superview?.bounds.size ?? ToastWindow.shared.bounds.size
    let containerWidth = containerSize.width
    let containerHeight = containerSize.height
    let isPortrait = containerHeight >= containerWidth

    let maxTextWidth = max(
      0,
      containerWidth * self.maxWidthRatio - self.textInsets.left - self.textInsets.right
    )
    let textSize = self.measuredTextSize(maxWidth: maxTextWidth)
    self.textLabel.frame = CGRect(
      x: self.textInsets.left,
      y: self.textInsets.top,
      width: textSize.width,
      height: textSize.height
    )
    self.backgroundView.frame = CGRect(
      x: 0,
      y: 0,
      width: textSize.width + self.textInsets.left + self.textInsets.right,
      height: textSize.height + self.textInsets.top + self.textInsets.bottom
    )

    var y = self.position == .top
      ? self.topOffset
      : (isPortrait ? self.bottomOffsetPortrait : self.bottomOffsetLandscape)
    if #available(iOS 11.0, *), useSafeAreaOffset {
      y += self.position == .top ? ToastWindow.shared.safeAreaInsets.top : ToastWindow.shared.safeAreaInsets.bottom
    }

    let backgroundViewSize = self.backgroundView.frame.size
    let x = (containerWidth - backgroundViewSize.width) * 0.5
    if self.position != .top {
      y = containerHeight - (backgroundViewSize.height + y)
    }
    self.frame = CGRect(
      x: x,
      y: y,
      width: backgroundViewSize.width,
      height: backgroundViewSize.height
    )
  }

  /// Short text keeps the width of one line. Longer text wraps inside `maxWidth`
  /// and the toast grows with the resulting height.
  /// Measuring with center alignment makes `UILabel` report the full proposed
  /// width and a single-line height, so the toast becomes wider than the screen.
  private func measuredTextSize(maxWidth: CGFloat) -> CGSize {
    let hasText = (self.textLabel.text?.isEmpty == false)
      || ((self.textLabel.attributedText?.length ?? 0) > 0)
    guard maxWidth > 0, hasText else {
      return .zero
    }
    let previousAlignment = self.textLabel.textAlignment
    self.textLabel.textAlignment = .left
    self.textLabel.numberOfLines = 0
    self.textLabel.lineBreakMode = .byWordWrapping
    self.textLabel.preferredMaxLayoutWidth = maxWidth

    let singleLine = self.textLabel.sizeThatFits(
      CGSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)
    )
    let width = min(ceil(singleLine.width), maxWidth)
    let wrapped = self.textLabel.sizeThatFits(
      CGSize(width: width, height: CGFloat.greatestFiniteMagnitude)
    )
    self.textLabel.textAlignment = previousAlignment
    return CGSize(width: width, height: ceil(wrapped.height))
  }

  override open func hitTest(_ point: CGPoint, with event: UIEvent!) -> UIView? {
    if let superview = self.superview {
      let pointInWindow = self.convert(point, to: superview)
      let contains = self.frame.contains(pointInWindow)
      if contains && self.isUserInteractionEnabled {
        return self
      }
    }
    return nil
  }

}
