import ballerina/scan;

public isolated function second() returns int {
    @scan:Suppress {rules: ["ballerina:1"], reason: "Second reason"}
    int value = checkpanic int:fromString("2");
    return value;
}
