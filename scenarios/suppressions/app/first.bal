import ballerina/scan;

public isolated function first() returns int {
    @scan:Suppress {rules: ["ballerina:1"], reason: "Changed reason"}
    int value = checkpanic int:fromString("1");
    return value;
}
