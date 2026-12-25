import nativeBridge from 'libnative_bridge.so';

@Entry
@Component
struct Index {
  @State count: number = 20;
  @State result: number = nativeBridge.add(20, 22);

  build() {
    Column({ space: 16 }) {
      Text('HarmonyOS 7 Starter')
        .fontSize(26)
        .fontWeight(FontWeight.Bold)

      Text('API 26 • ArkTS Stage Model + Rust/C++ N-API')
        .fontSize(14)
        .fontColor('#666666')

      Text(`Rust N-API: ${this.count} + 22 = ${this.result}`)
        .id('NativeBridgeResult')
        .fontSize(18)
        .fontWeight(FontWeight.Medium)

      Button('Incrementa tramite Rust')
        .onClick(() => {
          this.count += 1;
          this.result = nativeBridge.add(this.count, 22);
        })
    }
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
    .height('100%')
    .width('100%')
    .padding(24)
  }
}
