// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts-upgradeable/proxy/utils/Initializable.sol";

contract EblNFT is Initializable {

    struct NFTInfo {
        string id;         // 正式提单源文件id
        address nftOwner;      // 出口企业或进口企业地址
        address holder;     // 承运人地址
        address sender;     // 目标链交易签名者地址
        bytes32 tokenId;    // 跨链资产id，hash(EBLOriginHash+hash(data))，合约里计算返回
        bytes32 originHash; // 正式提单 hash 值
        NFTState state;      // 状态，0-解锁状态，1-锁住状态
        string data;       // 附加数据
        uint256 createdAt;  // 创建时间
    }

    // 跨链状态
    enum CrossState {CrossState_Success, CrossState_Failed}

    // NFT 状态
    enum NFTState {NFTState_Unlock, NFTState_Lock}

    // Storage
    address owner;
    mapping(bytes32 => NFTInfo) private nftInfos;
    mapping(bytes32 => address) private ownerships;

    // events
    event MintEvent(NFTInfo nftInfo);
    event TransferEvent(NFTInfo nftInfo,address from,address to);
    event CrossChainTransferEvent(NFTInfo nftInfo,address from,address to);
    event CrossChainMintEvent(NFTInfo nftInfo);
    event UpdateCrossChainStatusEvent(NFTInfo nftInfo,CrossState crossState);

    function initialize() initializer public {
        owner=msg.sender;
    }

    modifier canTransfer(bytes32 tokenId,address from) {
        require(ownerships[tokenId] == from, "from is not nftOwner");
        _;
    }

    function Mint(string memory id,address nftOwner,address holder,bytes32 originHash,string memory data,uint256 createdAt) public {
        NFTInfo memory nftInfo;
        nftInfo.id=id;
        nftInfo.nftOwner=nftOwner;
        nftInfo.holder=holder;
        nftInfo.originHash=originHash;
        nftInfo.data=data;
        nftInfo.createdAt=createdAt;
        nftInfo.sender=msg.sender;
        nftInfo.state=NFTState.NFTState_Unlock;

        // 生成 tokenId
        bytes32 dataHash = keccak256(abi.encodePacked(nftInfo.data));
        nftInfo.tokenId = keccak256(abi.encodePacked(dataHash,nftInfo.originHash));

        nftInfos[nftInfo.tokenId]=nftInfo;
        ownerships[nftInfo.tokenId]=nftInfo.nftOwner;
        emit MintEvent(nftInfo);
    }

    function Transfer(bytes32 tokenId,address from,address to) public canTransfer(tokenId,from){
        NFTInfo memory nftInfo=nftInfos[tokenId];
        require(nftInfo.state == NFTState.NFTState_Unlock, "nft locked");

        nftInfo.sender=msg.sender;
        nftInfo.state=NFTState.NFTState_Lock;
        nftInfos[nftInfo.tokenId]=nftInfo;
        emit TransferEvent(nftInfo, from,to);
    }

    function CrossChainTransfer(bytes32 tokenId,address from,address to) public canTransfer(tokenId,from){
        NFTInfo memory nftInfo=nftInfos[tokenId];
        require(nftInfo.state == NFTState.NFTState_Lock, "only nft locked can crossChainTransfer");

        nftInfo.sender=msg.sender;
        nftInfos[nftInfo.tokenId]=nftInfo;
        emit CrossChainTransferEvent(nftInfo, from,to);
    }


    function CrossChainMint(string memory id,address nftOwner,address holder,bytes32 originHash,string memory data,uint256 createdAt) public {
        NFTInfo memory nftInfo;
        nftInfo.id=id;
        nftInfo.nftOwner=nftOwner;
        nftInfo.holder=holder;
        nftInfo.originHash=originHash;
        nftInfo.data=data;
        nftInfo.createdAt=createdAt;
        nftInfo.sender=msg.sender;
        nftInfo.state=NFTState.NFTState_Unlock;
        nftInfo.sender=msg.sender;
        nftInfo.state=NFTState.NFTState_Unlock;

        // 生成 tokenId
        bytes32 dataHash = keccak256(abi.encodePacked(nftInfo.data));
        nftInfo.tokenId = keccak256(abi.encodePacked(dataHash,nftInfo.originHash));

        nftInfos[nftInfo.tokenId]=nftInfo;
        ownerships[nftInfo.tokenId]=nftInfo.nftOwner;
        emit CrossChainMintEvent(nftInfo);
    }

    function UpdateCrossChainStatus(bytes32 tokenId,CrossState crossState) public {
        NFTInfo memory nftInfo=nftInfos[tokenId];
        nftInfo.sender=msg.sender;

        if(crossState == CrossState.CrossState_Success){
            nftInfo.nftOwner=address(0);
            ownerships[tokenId]=address(0);
        } else{
            nftInfo.state = NFTState.NFTState_Unlock;
        }

        nftInfos[nftInfo.tokenId]=nftInfo;
        emit UpdateCrossChainStatusEvent(nftInfo,crossState);
    }
}