import ballerina/scan;

public isolated function first() returns int {
    @scan:Suppress {rules: ["ballerina:1"], reason: "First reason"}
    int value = checkpanic int:fromString("1");
    return value;
}
