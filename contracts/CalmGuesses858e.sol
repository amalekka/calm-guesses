// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";

import {GoodBuildContext} from "./goodbuild/GoodBuildContext.sol";
import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

error AlreadySetUp();
error NotForThisWallet();
error CheckTheDetails();
error NotOpenRightNow();
error AlreadyDone();
error NothingToCollect();

abstract contract StudioApp is ReentrancyGuard, GoodBuildContext {
    using SafeERC20 for IERC20;

    IERC20 public immutable gd;
    /// The person this app belongs to: their own wallet, passed in, because GoodBuild's daily contract deploys it.
    address public publisher;
    /// G$ this app holds for people. Never more than its balance.
    uint256 public held;

    event MoneyIn(address indexed from, uint256 amount);
    event MoneyOut(address indexed to, uint256 amount);

    constructor(IERC20 gd_, address publisher_) {
        gd = gd_;
        if (publisher_ != address(0)) _start(publisher_);
    }

    /// Runs only while a pointer to the master is being created: a contract has no code until its creation ends.
    function setUp(address publisher_) external {
        if (address(this).code.length != 0 || publisher_ == address(0)) revert AlreadySetUp();
        _start(publisher_);
    }

    function _start(address publisher_) private {
        publisher = publisher_;
        _begin();
    }

    function _begin() internal virtual {}

    modifier onlyPublisher() {
        if (_msgSender() != publisher) revert NotForThisWallet();
        _;
    }

    function _take(uint256 amount) internal {
        if (amount == 0) revert CheckTheDetails();
        held += amount;
        emit MoneyIn(_msgSender(), amount);
        gd.safeTransferFrom(_msgSender(), address(this), amount);
    }

    function _give(address to, uint256 amount) internal {
        if (amount == 0) return;
        held -= amount;
        emit MoneyOut(to, amount);
        gd.safeTransfer(to, amount);
    }

    function _words(string calldata text) internal pure {
        if (bytes(text).length == 0 || bytes(text).length > 96) revert CheckTheDetails();
    }

    /// Longer writing: a page, a pitch, a message.
    function _long(string calldata text) internal pure {
        if (bytes(text).length == 0 || bytes(text).length > 280) revert CheckTheDetails();
    }

    /// Which records a page holds, newest first: the place after its newest one, and how many it has.
    function _page(uint256 count, uint256 back, uint256 size) internal pure returns (uint256 top, uint256 shown) {
        top = back > count / size ? 0 : count - back * size;
        shown = _min(top, size);
    }

    function _pages(uint256 count, uint256 size) internal pure returns (uint256) { return count == 0 ? 1 : (count + size - 1) / size; }

    function _min(uint256 a, uint256 b) internal pure returns (uint256) {
        return a < b ? a : b;
    }
}

contract CalmGuesses858e is StudioApp {
    constructor(IERC20 gd_, address publisher_) StudioApp(gd_, publisher_) {}

    error PickExactlyFive();
    error ThatIsNotTheTotal();

    struct Past { uint256 day; uint256 prize; uint256 solvers; bool canCollect; }
    struct Look { uint256 time; uint256 pages; uint256[16] tiles; uint256 target; bool solvedToday; uint256 streak; uint256 solves; uint256 sponsored; Past[7] week; }

    uint256 public solves;
    /// The day this app opened.
    uint256 public first;
    uint256 public sponsored;
    mapping(uint256 => uint256) public prizeOf;
    mapping(uint256 => uint256) public solversOf;
    mapping(uint256 => mapping(address => bool)) public solved;
    mapping(uint256 => mapping(address => bool)) public collected;
    mapping(address => uint256) public streakOf;

    function _begin() internal override { first = today(); }

    function today() public view returns (uint256) { return block.timestamp / 1 days; }

    /// Each person's own puzzle for a day. The target is made from five of their tiles, so it can always be solved.
    function puzzle(address player, uint256 day) public view returns (uint256[16] memory tiles, uint256 target) {
        uint256 seed = uint256(keccak256(abi.encode(address(this), player, day)));
        for (uint256 i; i < 16; ++i) tiles[i] = 3 + (seed >> (i * 8) & 0xff) % 47;
        uint256 at = (seed >> 200) % 16;
        uint256 step = 1 + 2 * ((seed >> 210) % 8);
        for (uint256 i; i < 5; ++i) target += tiles[(at + i * step) % 16];
    }

    function solve(uint256 picks) external {
        address me = _msgSender();
        uint256 day = today();
        if (solved[day][me]) revert AlreadyDone();
        (uint256[16] memory tiles, uint256 target) = puzzle(me, day);
        uint256 total;
        uint256 count;
        for (uint256 i; i < 16; ++i) if (picks >> i & 1 == 1) { total += tiles[i]; ++count; }
        if (count != 5 || picks >> 16 != 0) revert PickExactlyFive();
        if (total != target) revert ThatIsNotTheTotal();
        solved[day][me] = true;
        streakOf[me] = solved[day - 1][me] ? streakOf[me] + 1 : 1;
        ++solversOf[day];
        ++solves;
    }

    function sponsor(uint256 amount) external nonReentrant {
        prizeOf[today()] += amount;
        sponsored += amount;
        _take(amount);
    }

    function collect(uint256 day) external nonReentrant {
        if (day >= today() || !_owed(day, _msgSender())) revert NothingToCollect();
        collected[day][_msgSender()] = true;
        _give(_msgSender(), prizeOf[day] / solversOf[day]);
    }

    function moveOn(uint256 day) external {
        if (day >= today() || solversOf[day] != 0 || prizeOf[day] == 0) revert NotOpenRightNow();
        prizeOf[today()] += prizeOf[day];
        prizeOf[day] = 0;
    }

    function _owed(uint256 day, address who) private view returns (bool) { return solved[day][who] && !collected[day][who] && prizeOf[day] != 0; }

    function look(address user, uint256 back) external view returns (Look memory v) {
        uint256 day = today();
        v.time = block.timestamp;
        (v.tiles, v.target) = puzzle(user, day);
        v.solvedToday = solved[day][user];
        v.streak = solved[day][user] || solved[day - 1][user] ? streakOf[user] : 0;
        v.solves = solves;
        v.sponsored = sponsored;
        v.pages = (day - first) / 7 + 1;
        day -= _min(back, v.pages - 1) * 7;
        for (uint256 i; i < 7; ++i) v.week[i] = Past(day - i, prizeOf[day - i], solversOf[day - i], day - i != today() && _owed(day - i, user));
    }
}
