public isolated function first() returns int {
    int value = checkpanic int:fromString("1");
    return value;
}
