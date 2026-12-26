import localUnitTest from './LocalUnit.test';
import engineTest from './Engine.test';
import deviceEnvTest from './DeviceEnv.test';
import storageLogTest from './StorageLog.test';

export default function testsuite() {
  localUnitTest();
  engineTest();
  deviceEnvTest();
  storageLogTest();
}
