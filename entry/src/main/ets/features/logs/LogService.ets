import { ExecutionLog, LogResult, MAX_LOG_COUNT } from '../../common/models/Models';
import { AppStore } from '../../common/state/AppStore';

export class LogService {
  /** 新日志插入到最前面；超过 200 条时删除最旧记录。 */
  static append(entries: ExecutionLog[]): void {
    const logs: ExecutionLog[] = AppStore.getInstance().state.logs;
    for (let i = entries.length - 1; i >= 0; i--) {
      logs.unshift(entries[i]);
    }
    if (logs.length > MAX_LOG_COUNT) {
      logs.splice(MAX_LOG_COUNT, logs.length - MAX_LOG_COUNT);
    }
    AppStore.getInstance().persist();
  }

  static getAll(): ExecutionLog[] {
    return AppStore.getInstance().state.logs;
  }

  static clear(): void {
    AppStore.getInstance().state.logs.splice(0, AppStore.getInstance().state.logs.length);
    AppStore.getInstance().persist();
  }

  static resultLabel(result: LogResult): string {
    if (result === 'success') {
      return '执行成功';
    }
    if (result === 'notMatched') {
      return '条件不满足';
    }
    if (result === 'disabled') {
      return '规则停用';
    }
    if (result === 'conflictSkipped') {
      return '冲突跳过';
    }
    return '动作失败';
  }

  static resultColor(result: LogResult): string {
    if (result === 'success') {
      return '#00B39A';
    }
    if (result === 'conflictSkipped') {
      return '#F5A623';
    }
    if (result === 'failed') {
      return '#F05252';
    }
    return '#7A8699';
  }

  static formatTime(timestamp: number): string {
    const date: Date = new Date(timestamp);
    const pad = (value: number): string => value < 10 ? `0${value}` : `${value}`;
    return `${pad(date.getMonth() + 1)}-${pad(date.getDate())} ${pad(date.getHours())}:${pad(date.getMinutes())}:${pad(date.getSeconds())}`;
  }
}
