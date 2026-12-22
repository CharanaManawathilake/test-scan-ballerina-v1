public isolated function second() returns int {
    int value = checkpanic int:fromString("2");
    return value;
}
