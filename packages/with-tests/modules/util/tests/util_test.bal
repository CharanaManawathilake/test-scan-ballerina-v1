import ballerina/scan;
import ballerina/test;

@test:Config {}
function testDouble() {
    @scan:Suppress {rules: ["ballerina:1"], reason: "Test data"}
    int value = checkpanic int:fromString("2");
    test:assertEquals(double(value), 4);
}
