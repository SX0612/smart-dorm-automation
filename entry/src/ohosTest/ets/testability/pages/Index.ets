@Entry
@Component
struct TestIndex {
  @State message: string = '智宿联动自动化测试运行中';

  build() {
    Column({ space: 12 }) {
      Text(this.message)
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
      Text('测试结果请查看运行日志')
        .fontSize(12)
        .fontColor('#7A8699')
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .backgroundColor('#F3F6FC')
  }
}
