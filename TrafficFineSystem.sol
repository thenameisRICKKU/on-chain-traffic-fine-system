// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

contract TrafficSystem {
    
    // --- State Variables ---
    address public admin;
    address public pendingAdmin; // 2-step admin transfer
    uint256 private nextViolationId;

    // --- Enums & Structs ---
    enum Status { Issued, Contested, Upheld, Dismissed, Paid }

    struct Violation {
        uint256 violationId;
        address officerAddress;
        address vehicleOwner;
        string vehicleId;
        string violationType;
        uint256 fineAmount;
        uint256 issuedAt;
        Status status;
        string contestReason;
        uint256 contestDeadline;
    }

    // --- Mappings ---
    mapping(address => bool) public isOfficer;
    mapping(address => bool) public isMagistrate;
    mapping(uint256 => Violation) public violations;
    mapping(address => uint256[]) public violationsByOwner;
    mapping(address => uint256[]) public violationsByOfficer;

    // --- Events ---
    event OfficerRegistered(address indexed officer);
    event OfficerRevoked(address indexed officer);
    event MagistrateRegistered(address indexed magistrate);
    event MagistrateRevoked(address indexed magistrate);
    event ViolationIssued(uint256 indexed violationId, address indexed officer, address indexed vehicleOwner, string violationType, uint256 fineAmount);
    event ViolationContested(uint256 indexed violationId, address indexed vehicleOwner, string reason);
    event ViolationAdjudicated(uint256 indexed violationId, address indexed magistrate, bool upheld);
    event FinePaid(uint256 indexed violationId, address indexed payer, uint256 amount);
    event FinesWithdrawn(address indexed admin, uint256 amount);
    event AdminTransferStarted(address indexed currentAdmin, address indexed pendingAdmin);
    event AdminTransferCompleted(address indexed previousAdmin, address indexed newAdmin);

    // --- Modifiers ---
    modifier onlyAdmin() {
        require(msg.sender == admin, "Only admin can perform this action");
        _;
    }

    modifier onlyOfficer() {
        require(isOfficer[msg.sender], "Only registered officers can perform this action");
        _;
    }

    modifier onlyMagistrate() {
        require(isMagistrate[msg.sender], "Only registered magistrates can perform this action");
        _;
    }

    modifier onlyOwner(uint256 _violationId) {
        require(msg.sender == violations[_violationId].vehicleOwner, "Only the named vehicle owner can perform this action");
        _;
    }

    // Explicit existence check to prevent interacting with default empty structs
    modifier violationExists(uint256 _violationId) {
        require(_violationId > 0 && _violationId < nextViolationId, "Violation does not exist");
        _;
    }

    // --- Constructor ---
    constructor() {
        admin = msg.sender; 
        nextViolationId = 1; 
    }

    // --- Admin & RBAC Management Functions ---

    // 2-Step Admin Transfer (Step 1)
    function transferAdmin(address newAdmin) external onlyAdmin {
        require(newAdmin != address(0), "New admin cannot be the zero address");
        pendingAdmin = newAdmin;
        emit AdminTransferStarted(admin, pendingAdmin);
    }

    // 2-Step Admin Transfer (Step 2)
    function acceptAdmin() external {
        require(msg.sender == pendingAdmin, "Only the pending admin can accept");
        address oldAdmin = admin;
        admin = pendingAdmin;
        pendingAdmin = address(0);
        emit AdminTransferCompleted(oldAdmin, admin);
    }

    function registerOfficer(address officer) external onlyAdmin {
        require(!isOfficer[officer], "Address is already an officer");
        require(!isMagistrate[officer], "Separation of Duties: Cannot be both officer and magistrate");
        isOfficer[officer] = true;
        emit OfficerRegistered(officer);
    }

    // Ability to revoke compromised/fired officers
    function revokeOfficer(address officer) external onlyAdmin {
        require(isOfficer[officer], "Address is not an officer");
        isOfficer[officer] = false;
        emit OfficerRevoked(officer);
    }

    function registerMagistrate(address magistrate) external onlyAdmin {
        require(!isMagistrate[magistrate], "Address is already a magistrate");
        require(!isOfficer[magistrate], "Separation of Duties: Cannot be both officer and magistrate");
        isMagistrate[magistrate] = true;
        emit MagistrateRegistered(magistrate);
    }

    // Ability to revoke compromised/fired magistrates
    function revokeMagistrate(address magistrate) external onlyAdmin {
        require(isMagistrate[magistrate], "Address is not a magistrate");
        isMagistrate[magistrate] = false;
        emit MagistrateRevoked(magistrate);
    }

    // --- Core Functions ---

    function issueViolation(
        address vehicleOwner, 
        string memory vehicleId, 
        string memory violationType, 
        uint256 fineAmount
    ) external onlyOfficer {
        require(vehicleOwner != address(0), "Invalid vehicle owner address");
        require(fineAmount > 0, "Fine amount must be greater than zero"); // Prevent 0-value fine spam

        uint256 vId = nextViolationId++;
        uint256 deadline = block.timestamp + 30 days;

        violations[vId] = Violation({
            violationId: vId,
            officerAddress: msg.sender,
            vehicleOwner: vehicleOwner,
            vehicleId: vehicleId,
            violationType: violationType,
            fineAmount: fineAmount,
            issuedAt: block.timestamp,
            status: Status.Issued,
            contestReason: "",
            contestDeadline: deadline
        });

        violationsByOwner[vehicleOwner].push(vId);
        violationsByOfficer[msg.sender].push(vId);

        emit ViolationIssued(vId, msg.sender, vehicleOwner, violationType, fineAmount);
    }

    function contestViolation(uint256 violationId, string memory reason) 
        external 
        violationExists(violationId) // Enforce existence
        onlyOwner(violationId) 
    {
        Violation storage v = violations[violationId];
        
        require(v.status == Status.Issued, "Violation must be in 'Issued' status to be contested");
        require(block.timestamp <= v.contestDeadline, "Contest window has closed");

        v.status = Status.Contested;
        v.contestReason = reason;

        emit ViolationContested(violationId, msg.sender, reason);
    }

    function adjudicateViolation(uint256 violationId, bool uphold) 
        external 
        violationExists(violationId) // Enforce existence
        onlyMagistrate 
    {
        Violation storage v = violations[violationId];
        
        require(v.status == Status.Contested, "Only contested violations can be adjudicated");
        require(v.officerAddress != msg.sender, "Separation of Duties: Magistrate cannot adjudicate their own issued fine"); // NEW: Extra SoD check

        if (uphold) {
            v.status = Status.Upheld;
        } else {
            v.status = Status.Dismissed;
        }

        emit ViolationAdjudicated(violationId, msg.sender, uphold);
    }

    function payFine(uint256 violationId) 
        external 
        payable 
        violationExists(violationId) // Enforce existence
        onlyOwner(violationId) 
    {
        Violation storage v = violations[violationId];

        require(v.status == Status.Issued || v.status == Status.Upheld, "Cannot pay: fine is either already paid, contested, or dismissed");
        require(msg.value == v.fineAmount, "Exact fine amount in wei must be sent");

        v.status = Status.Paid;

        emit FinePaid(violationId, msg.sender, msg.value);
    }

    function withdrawFines() external onlyAdmin {
        uint256 balance = address(this).balance;
        require(balance > 0, "No funds to withdraw");

        (bool success, ) = admin.call{value: balance}("");
        require(success, "Transfer failed");

        emit FinesWithdrawn(admin, balance);
    }

    function getViolationsByOwner(address owner) external view returns (uint256[] memory) {
        return violationsByOwner[owner];
    }
}