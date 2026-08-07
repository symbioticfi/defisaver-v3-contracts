// SPDX-License-Identifier: MIT

pragma solidity =0.8.24;

interface ISymbioticWithdrawalQueue {
    function vault() external view returns (address);

    function totalRequests() external view returns (uint256);

    function pendingShares() external view returns (uint256);

    function requests(uint256 _tokenId)
        external
        view
        returns (uint256 shares, uint256 sharesClaimed, uint256 prevRequestSum);

    function claimable(uint256 _tokenId) external view returns (uint256 assets, uint256 shares);

    function ownerOf(uint256 _tokenId) external view returns (address);

    function requestRedeem(uint256 _shares, address _receiver) external returns (uint256 tokenId);

    function claim(uint256 _tokenId, address _receiver)
        external
        returns (uint256 assets, uint256 shares);

    function fill() external returns (uint256 assets, uint256 shares);
}
