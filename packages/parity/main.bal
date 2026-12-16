import ballerina/io;

public type Credentials record {|
    string username;
    string password;
|};

class Counter {
    private int count = 0;
    private int unused = 0;

    function next() returns int {
        self.count += 1;
        return self.count;
    }
}

public function add(int a, int b) returns int {
    return a;
}

public function main() {
    int value = checkpanic int:fromString("42");
    value = value;
    if value == value {
        io:println("always true");
    }
    Counter counter = new;
    io:println(add(value, counter.next()));
    Credentials credentials = {username: "admin", password: "s3cr3t-Passw0rd"};
    io:println(credentials.username);
}
