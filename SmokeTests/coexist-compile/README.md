# coexist-compile

Build-only check that this SDK's extension points do not make `dd` ambiguous in an app that also links
another SDK publishing its own `dd` on the same types (issue #18347). `OtherSDKStandIn` plays that SDK.

```bash
xcodebuild build -scheme CoexistCompile -destination 'generic/platform=iOS Simulator'
```

Run it from this directory. It fails with `ambiguous use of 'dd'` while a type is extended by both.
