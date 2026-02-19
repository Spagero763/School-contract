// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

contract SchoolManagement {

    address public owner;

    enum Level { L100, L200, L300, L400 }
    enum PaymentStatus { Unpaid, Paid }

    struct Student {
        uint256 id;
        address wallet;
        string name;
        string email;
        Level level;
        PaymentStatus status;
        uint256 paidAt;
    }

    struct Staff {
        uint256 id;
        address wallet;
        string name;
        string role;
        uint256 salary;
        uint256 lastPaidAt;
    }

    mapping(Level => uint256) public tuitionFee;
    mapping(address => Student) private students;
    mapping(address => Staff) private staffs;
    mapping(address => bool) public isStudent;
    mapping(address => bool) public isStaff;

    address[] private studentList;
    address[] private staffList;

    uint256 private studentCount;
    uint256 private staffCount;
    uint256 public schoolBalance;

    event StudentRegistered(address indexed wallet, string name, Level level, uint256 paidAt);
    event FeePaid(address indexed wallet, uint256 amount, uint256 paidAt);
    event StaffRegistered(address indexed wallet, string name, string role);
    event StaffPaid(address indexed wallet, uint256 amount, uint256 paidAt);

    modifier onlyOwner() {
        require(msg.sender == owner, "Not authorized");
        _;
    }

    constructor() {
        owner = msg.sender;
        tuitionFee[Level.L100] = 0.005 ether;
        tuitionFee[Level.L200] = 0.008 ether;
        tuitionFee[Level.L300] = 0.010 ether;
        tuitionFee[Level.L400] = 0.012 ether;
    }

    function setTuitionFee(Level _level, uint256 _fee) external onlyOwner {
        require(_fee > 0, "Fee must be greater than 0");
        tuitionFee[_level] = _fee;
    }

    function registerStudent(string calldata _name, string calldata _email, Level _level) external payable {
        require(!isStudent[msg.sender], "Already registered");
        require(msg.value >= tuitionFee[_level], "Insufficient fee");

        studentCount++;
        students[msg.sender] = Student(studentCount, msg.sender, _name, _email, _level, PaymentStatus.Paid, block.timestamp);
        studentList.push(msg.sender);
        isStudent[msg.sender] = true;
        schoolBalance += tuitionFee[_level];

        uint256 excess = msg.value - tuitionFee[_level];
        if (excess > 0) payable(msg.sender).transfer(excess);

        emit StudentRegistered(msg.sender, _name, _level, block.timestamp);
        emit FeePaid(msg.sender, tuitionFee[_level], block.timestamp);
    }

    function payFee() external payable {
        require(isStudent[msg.sender], "Not a registered student");
        Student storage s = students[msg.sender];
        require(s.status == PaymentStatus.Unpaid, "Fee already paid");
        require(msg.value >= tuitionFee[s.level], "Insufficient fee");

        s.status = PaymentStatus.Paid;
        s.paidAt = block.timestamp;
        schoolBalance += tuitionFee[s.level];

        uint256 excess = msg.value - tuitionFee[s.level];
        if (excess > 0) payable(msg.sender).transfer(excess);

        emit FeePaid(msg.sender, tuitionFee[s.level], block.timestamp);
    }

    function registerStaff(address _wallet, string calldata _name, string calldata _role, uint256 _salary) external onlyOwner {
        require(!isStaff[_wallet], "Already registered");
        require(_wallet != address(0), "Invalid address");
        require(_salary > 0, "Salary required");

        staffCount++;
        staffs[_wallet] = Staff(staffCount, _wallet, _name, _role, _salary, 0);
        staffList.push(_wallet);
        isStaff[_wallet] = true;

        emit StaffRegistered(_wallet, _name, _role);
    }

    function payStaff(address _wallet) external onlyOwner {
        require(isStaff[_wallet], "Staff not found");
        Staff storage s = staffs[_wallet];
        require(schoolBalance >= s.salary, "Insufficient school balance");

        schoolBalance -= s.salary;
        s.lastPaidAt = block.timestamp;
        payable(_wallet).transfer(s.salary);

        emit StaffPaid(_wallet, s.salary, block.timestamp);
    }

    function withdraw(uint256 _amount) external onlyOwner {
        require(_amount <= schoolBalance, "Exceeds balance");
        schoolBalance -= _amount;
        payable(owner).transfer(_amount);
    }

    function getStudent(address _wallet) external view returns (Student memory) {
        require(isStudent[_wallet], "Student not found");
        return students[_wallet];
    }

    function getMyDetails() external view returns (Student memory) {
        require(isStudent[msg.sender], "Not registered");
        return students[msg.sender];
    }

    function getAllStudents() external view returns (Student[] memory) {
        Student[] memory result = new Student[](studentList.length);
        for (uint256 i = 0; i < studentList.length; i++) {
            result[i] = students[studentList[i]];
        }
        return result;
    }

    function getStaff(address _wallet) external view onlyOwner returns (Staff memory) {
        require(isStaff[_wallet], "Staff not found");
        return staffs[_wallet];
    }

    function getAllStaff() external view onlyOwner returns (Staff[] memory) {
        Staff[] memory result = new Staff[](staffList.length);
        for (uint256 i = 0; i < staffList.length; i++) {
            result[i] = staffs[staffList[i]];
        }
        return result;
    }

    receive() external payable {
        schoolBalance += msg.value;
    }
}
