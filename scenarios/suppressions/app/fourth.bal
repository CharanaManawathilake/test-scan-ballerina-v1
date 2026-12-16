import ballerina/scan;

public isolated function fourth() returns int {
    @scan:Suppress {rules: ["ballerina:1"], reason: "Stays suppressed"}
    int value = checkpanic int:fromString("4");
    return value;
}
