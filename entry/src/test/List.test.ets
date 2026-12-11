import localUnitTest from './LocalUnit.test';
import smartDormTest from './SmartDorm.test';

export default function testsuite() {
  localUnitTest();
  smartDormTest();
}
